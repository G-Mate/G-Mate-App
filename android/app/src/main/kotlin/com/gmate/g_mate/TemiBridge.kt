package com.gmate.g_mate

import android.os.Handler
import android.os.Looper
import com.robotemi.sdk.Robot
import com.robotemi.sdk.SttLanguage
import com.robotemi.sdk.TtsRequest
import com.robotemi.sdk.constants.Gender
import com.robotemi.sdk.constants.HomeScreenMode
import com.robotemi.sdk.constants.SequenceCommand
import com.robotemi.sdk.listeners.OnConversationStatusChangedListener
import com.robotemi.sdk.listeners.OnRobotReadyListener
import com.robotemi.sdk.permission.OnRequestPermissionResultListener
import com.robotemi.sdk.permission.Permission
import com.robotemi.sdk.sequence.OnSequencePlayStatusChangedListener
import com.robotemi.sdk.voice.model.TtsVoice
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Flutter 플랫폼 채널과 temi SDK를 잇는 브리지.
 *
 * Dart 명령(`gmate/robot`)은 [Robot] 호출로 바꾸고, temi 리스너 콜백은
 * `{"type": ...}` Map으로 바꿔 `gmate/robot/events`로 보낸다.
 * temi가 아닌 기기(에뮬레이터)에서는 `onRobotReady`가 오지 않으므로
 * [isReady]가 false로 남고, 명령은 `NOT_READY` 오류로 답한다.
 */
class TemiBridge(
    messenger: BinaryMessenger,
    private val onExitRequested: () -> Unit,
) :
    MethodChannel.MethodCallHandler,
    EventChannel.StreamHandler,
    OnRobotReadyListener,
    OnConversationStatusChangedListener,
    OnSequencePlayStatusChangedListener,
    OnRequestPermissionResultListener,
    Robot.AsrListener,
    Robot.TtsListener {

    private val methodChannel = MethodChannel(messenger, RobotChannels.METHOD)
    private val eventChannel = EventChannel(messenger, RobotChannels.EVENTS)
    private val mainHandler = Handler(Looper.getMainLooper())
    private val robot: Robot = Robot.getInstance()
    private var eventSink: EventChannel.EventSink? = null

    /** `onRobotReady(true)`를 받았는지. false면 temi SDK를 부르지 않는다. */
    private var isReady = false

    /**
     * SETTINGS 권한이 없어 적용하지 못한 설정. 권한을 허용받으면 바로 적용한다.
     * (이동 속도, 목소리, 음량 모두 SETTINGS 권한이 필요하다.)
     */
    private var pendingSpeed: Float? = null
    private var pendingVoice: TtsVoice? = null
    private var pendingVolume: Int? = null

    init {
        methodChannel.setMethodCallHandler(this)
        eventChannel.setStreamHandler(this)
    }

    /** 화면이 보일 때(Activity onStart) temi 리스너를 붙인다. */
    fun attach() {
        robot.addOnRobotReadyListener(this)
        robot.addTtsListener(this)
        robot.addAsrListener(this)
        robot.addOnConversationStatusChangedListener(this)
        robot.addOnSequencePlayStatusChangedListener(this)
        robot.addOnRequestPermissionResultListener(this)
    }

    /** 화면이 가려질 때(Activity onStop) temi 리스너를 뗀다. */
    fun detach() {
        robot.removeOnRobotReadyListener(this)
        robot.removeTtsListener(this)
        robot.removeAsrListener(this)
        robot.removeOnConversationStatusChangedListener(this)
        robot.removeOnSequencePlayStatusChangedListener(this)
        robot.removeOnRequestPermissionResultListener(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method == "isReady") {
            result.success(isReady)
            return
        }
        if (!isReady) {
            result.error(NOT_READY, "temi가 준비되지 않았습니다 (onRobotReady 전)", null)
            return
        }
        when (call.method) {
            "speak" -> {
                val text = call.argument<String>("text")
                if (text == null) {
                    result.error(BAD_ARGUMENT, "text가 없습니다", null)
                    return
                }
                robot.speak(TtsRequest.create(text, false))
                result.success(null)
            }
            "cancelAllTtsRequests" -> {
                robot.cancelAllTtsRequests()
                result.success(null)
            }
            "askQuestion" -> {
                val text = call.argument<String>("text")
                if (text == null) {
                    result.error(BAD_ARGUMENT, "text가 없습니다", null)
                    return
                }
                robot.askQuestion(text)
                result.success(null)
            }
            "exitApp" -> {
                // 키오스크를 풀지 않고 닫으면 temi가 홈 대신 이 앱을 곧바로 다시 연다.
                try {
                    robot.showTopBar()
                    if (call.argument<Boolean>("resetHome") == true) {
                        // 홈 지정까지 풀지 않으면 닫아도 temi 홈이 이 앱을 다시 연다.
                        robot.setKioskModeOn(false, HomeScreenMode.DEFAULT)
                    } else {
                        robot.setKioskModeOn(false)
                    }
                } catch (t: Throwable) {
                    android.util.Log.w("GMate", "키오스크 해제 실패: ${t.javaClass.simpleName}: ${t.message}")
                }
                result.success(null)
                mainHandler.post(onExitRequested)
            }
            "getSequences" -> {
                val tags = call.argument<List<String>>("tags") ?: emptyList()
                // 권한이 없으면 요청만 하고 빈 목록을 돌려준다 (허용 뒤 다시 불러오면 나온다).
                if (!requestSequencePermission()) {
                    result.success(emptyList<Map<String, Any?>>())
                    return
                }
                // 이미지 주소를 받을 때 네트워크를 쓸 수 있어 메인 스레드를 막지 않게 따로 돌린다.
                Thread {
                    val response: Any = try {
                        // SDK가 태그로 거른 결과가 기기마다 다를 수 있어 전부 받아 태그가 겹치는 것만 담는다.
                        val all = robot.getAllSequences() ?: emptyList()
                        val sequences = all.filter { s -> tags.isEmpty() || s.tags.any { it in tags } }
                        android.util.Log.i("GMate", "시퀀스 전체 ${all.size}개, 태그 $tags 일치 ${sequences.size}개")
                        val urls = signedImageUrls(sequences.mapNotNull { it.imageKey?.takeIf { k -> k.isNotBlank() } })
                        sequences.map {
                            mapOf(
                                "id" to it.id,
                                "name" to it.name,
                                "description" to it.description,
                                "tags" to it.tags,
                                "numberOfSteps" to it.numberOfSteps,
                                "imageUrl" to it.imageKey?.let { k -> urls[k] },
                            )
                        }
                    } catch (t: Throwable) {
                        android.util.Log.w("GMate", "시퀀스 읽기 실패: ${t.javaClass.simpleName}: ${t.message}")
                        t
                    }
                    mainHandler.post {
                        if (response is Throwable) {
                            result.error("SEQUENCES_FAILED", response.message, null)
                        } else {
                            result.success(response)
                        }
                    }
                }.start()
            }
            "getMaps" -> {
                // 지도 목록은 temi 센터에 등록된 것이다. 층마다 지도 하나를 쓴다.
                try {
                    val maps = (robot.getMapList() ?: emptyList()).map {
                        mapOf("id" to (property(it, "id") ?: ""), "name" to (property(it, "name") ?: ""))
                    }
                    result.success(maps)
                } catch (t: Throwable) {
                    android.util.Log.w("GMate", "지도 목록 읽기 실패: ${t.javaClass.simpleName}: ${t.message}")
                    result.error("MAPS_FAILED", t.message, null)
                }
            }
            "loadMap" -> {
                val id = call.argument<String>("id")
                if (id == null) {
                    result.error(BAD_ARGUMENT, "id가 없습니다", null)
                    return
                }
                robot.loadMap(id)
                result.success(null)
            }
            "describeMaps" -> {
                // getMapData는 오래 걸릴 수 있어 메인 스레드를 막지 않게 따로 돌린다.
                Thread {
                    val text = describeMaps()
                    android.util.Log.i("GMate", text)
                    mainHandler.post { result.success(text) }
                }.start()
            }
            "getZoneMap" -> {
                // getMapData는 오래 걸릴 수 있어 메인 스레드를 막지 않게 따로 돌린다.
                Thread {
                    val zoneMap = try {
                        readZoneMap()
                    } catch (t: Throwable) {
                        android.util.Log.w("GMate", "zone 읽기 실패: ${t.javaClass.simpleName}: ${t.message}")
                        emptyMap<String, Any?>()
                    }
                    mainHandler.post { result.success(zoneMap) }
                }.start()
            }
            "playSequence" -> {
                val id = call.argument<String>("id")
                if (id == null) {
                    result.error(BAD_ARGUMENT, "id가 없습니다", null)
                    return
                }
                // 두 번째 인자는 withPlayer(SDK 1.138.0 jar 확인)다. true면 temi의 시퀀스 플레이어
                // 패널(일시정지·재생·이전·다음)을 띄우므로 앱 화면을 그대로 두려고 false로 부른다.
                robot.playSequence(id, false)
                result.success(null)
            }
            "stopSequence" -> {
                robot.controlSequence(SequenceCommand.STOP)
                result.success(null)
            }
            "finishConversation" -> {
                robot.finishConversation()
                result.success(null)
            }
            "setGoToSpeed" -> {
                // 0.1 m/s 단위 정수(7 = 0.7 m/s). temi는 0.1~1.5 m/s를 받는다.
                val tenths = call.argument<Int>("tenths")
                if (tenths == null || tenths !in 1..15) {
                    result.error(BAD_ARGUMENT, "tenths가 맞지 않습니다", null)
                    return
                }
                val level = tenths / 10f
                pendingSpeed = level
                if (!requestSettingsPermission()) {
                    result.error(NO_PERMISSION, "SETTINGS 권한을 허용하면 적용됩니다", null)
                    return
                }
                applyPendingSettings()
                result.success(null)
            }
            "setTtsVoice" -> {
                val gender = if (call.argument<String>("gender") == "male") Gender.MALE else Gender.FEMALE
                val speed = call.argument<Double>("speed")?.toFloat()
                val pitch = call.argument<Int>("pitch")
                if (speed == null || pitch == null) {
                    result.error(BAD_ARGUMENT, "speed나 pitch가 없습니다", null)
                    return
                }
                pendingVoice = TtsVoice(gender, speed, pitch)
                call.argument<Int>("volume")?.let { pendingVolume = it }
                if (!requestSettingsPermission()) {
                    result.error(NO_PERMISSION, "SETTINGS 권한을 허용하면 적용됩니다", null)
                    return
                }
                applyPendingSettings()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
        // 늦게 구독해도 지금 준비 상태를 알 수 있게 한 번 보낸다.
        emit(mapOf("type" to "robotReady", "isReady" to isReady))
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
    }

    override fun onRobotReady(isReady: Boolean) {
        this.isReady = isReady
        if (isReady) {
            becomeKioskApp()
            requestSequencePermission()
            requestSettingsPermission()
        }
        emit(mapOf("type" to "robotReady", "isReady" to isReady))
    }

    /**
     * 시퀀스를 읽고 재생하려면 temi의 SEQUENCE 권한이 필요하다. 권한이 없으면
     * `getAllSequences`가 빈 목록을 돌려주므로, 없을 때 temi 화면에 허용 요청을 띄운다.
     */
    private fun requestSequencePermission(): Boolean {
        return try {
            val granted = robot.checkSelfPermission(Permission.SEQUENCE) == Permission.GRANTED
            if (!granted) robot.requestPermissions(listOf(Permission.SEQUENCE), SEQUENCE_PERMISSION_REQUEST)
            android.util.Log.i("GMate", "시퀀스 권한 허용=$granted")
            granted
        } catch (t: Throwable) {
            android.util.Log.w("GMate", "시퀀스 권한 확인 실패: ${t.javaClass.simpleName}: ${t.message}")
            false
        }
    }

    /** 이동 속도·목소리·음량을 바꾸려면 temi의 SETTINGS 권한이 필요하다. 없으면 허용 요청을 띄운다. */
    private fun requestSettingsPermission(): Boolean {
        return try {
            val granted = robot.checkSelfPermission(Permission.SETTINGS) == Permission.GRANTED
            if (!granted) robot.requestPermissions(listOf(Permission.SETTINGS), SETTINGS_PERMISSION_REQUEST)
            android.util.Log.i("GMate", "설정 권한 허용=$granted")
            granted
        } catch (t: Throwable) {
            android.util.Log.w("GMate", "설정 권한 확인 실패: ${t.javaClass.simpleName}: ${t.message}")
            false
        }
    }

    /** 받아 둔 이동 속도·목소리·음량을 temi에 넘긴다. 하나가 실패해도 나머지는 계속한다. */
    private fun applyPendingSettings() {
        pendingSpeed?.let {
            try {
                // 0.1~1.5 m/s를 직접 정한다. 반환값은 temi가 돌려주는 결과 코드이며 의미는 실기에서 확인한다.
                android.util.Log.i("GMate", "이동 속도 ${it}m/s 적용=${robot.setCurrentGoToSpeed(it)}")
            } catch (t: Throwable) {
                android.util.Log.w("GMate", "이동 속도 적용 실패: ${t.javaClass.simpleName}: ${t.message}")
            }
        }
        pendingVoice?.let {
            try {
                // false면 이 temi 버전이 목소리 설정을 지원하지 않는다(Global 버전만 지원).
                android.util.Log.i("GMate", "목소리 적용=${robot.setTtsVoice(it)}")
            } catch (t: Throwable) {
                android.util.Log.w("GMate", "목소리 적용 실패: ${t.javaClass.simpleName}: ${t.message}")
            }
        }
        pendingVolume?.let {
            try {
                robot.setVolume(it)
            } catch (t: Throwable) {
                android.util.Log.w("GMate", "음량 적용 실패: ${t.javaClass.simpleName}: ${t.message}")
            }
        }
    }

    /** [target]의 [name] 값을 getter나 필드에서 읽는다. SDK 모델 클래스의 모양이 바뀌어도 빌드가 깨지지 않게 리플렉션을 쓴다. */
    private fun property(target: Any, name: String): String? {
        val getter = "get" + name.replaceFirstChar { it.uppercase() }
        return try {
            target.javaClass.getMethod(getter).invoke(target)?.toString()
        } catch (e: Exception) {
            try {
                target.javaClass.getField(name).get(target)?.toString()
            } catch (e2: Exception) {
                null
            }
        }
    }

    /**
     * 지금 지도의 zone(이름과 꼭짓점)과 위치(이름과 좌표)를 읽는다.
     *
     * 위치 이름은 지도 데이터의 위치 Layer(`layerData`)와 층별 `Location`에서 모으고,
     * 같은 이름은 한 번만 담는다. 읽지 못한 부분은 빈 목록이라 Dart 쪽이 태그로 대신한다.
     */
    private fun readZoneMap(): Map<String, Any?> {
        val data = try { robot.getMapData() } catch (t: Throwable) { null }
        val zoneLayers = (try { robot.getAllZones() } catch (t: Throwable) { null }).orEmpty()
            .ifEmpty { data?.zones.orEmpty() }
        val zones = zoneLayers.map { layer ->
            mapOf(
                "name" to (layer.zoneProperty?.name ?: ""),
                "points" to layer.layerPoses.orEmpty().map { mapOf("x" to it.x.toDouble(), "y" to it.y.toDouble()) },
            )
        }
        val locations = LinkedHashMap<String, Map<String, Any?>>()
        data?.locations.orEmpty().forEach { layer ->
            val name = layer.layerData?.trim().orEmpty()
            val pose = layer.layerPoses.orEmpty().firstOrNull()
            if (name.isNotEmpty() && pose != null) {
                locations.putIfAbsent(name, mapOf("name" to name, "x" to pose.x.toDouble(), "y" to pose.y.toDouble()))
            }
        }
        try {
            robot.getAllFloors().orEmpty().forEach { floor ->
                floor.locations.forEach { loc ->
                    val name = loc.name.trim()
                    if (name.isNotEmpty()) {
                        locations.putIfAbsent(name, mapOf("name" to name, "x" to loc.x.toDouble(), "y" to loc.y.toDouble()))
                    }
                }
            }
        } catch (t: Throwable) {
            android.util.Log.w("GMate", "층별 위치 읽기 실패: ${t.javaClass.simpleName}: ${t.message}")
        }
        return mapOf(
            "mapName" to (data?.mapName ?: ""),
            "zones" to zones,
            "locations" to locations.values.toList(),
        )
    }

    /** 지도·층·위치 정보를 글로 모은다. zone 같은 분류가 오는지 실기에서 확인하는 진단용이다. */
    private fun describeMaps(): String {
        val out = StringBuilder()
        fun section(title: String, body: () -> Any?) {
            out.append("[").append(title).append("]\n")
            try {
                out.append(body() ?: "(없음)")
            } catch (t: Throwable) {
                out.append("읽기 실패: ").append(t.javaClass.simpleName).append(": ").append(t.message)
            }
            out.append("\n\n")
        }
        section("지도 목록") { robot.getMapList()?.joinToString("\n") }
        section("층 사용 여부") { robot.isMultiFloorEnabled() }
        section("현재 층") { robot.getCurrentFloor() }
        section("전체 층") { robot.getAllFloors()?.joinToString("\n") }
        section("위치 이름") { robot.locations.joinToString(", ") }
        section("지도 데이터") {
            robot.getMapData()?.let { data ->
                "mapName=${property(data, "mapName")}, mapId=${property(data, "mapId")}\n" +
                    "locations=${property(data, "locations")}"
            }
        }
        return out.toString().trim()
    }

    /** 이미지 키를 센터가 서명한 주소로 바꾼다. 네트워크가 없거나 실패하면 빈 맵(화면은 아이콘 그림을 씀). */
    private fun signedImageUrls(keys: List<String>): Map<String, String> {
        if (keys.isEmpty()) return emptyMap()
        return try {
            robot.getSignedUrlByMediaKey(keys).associate { it.first to it.second }
        } catch (t: Throwable) {
            android.util.Log.w("GMate", "이미지 주소 받기 실패: ${t.javaClass.simpleName}: ${t.message}")
            emptyMap()
        }
    }

    override fun onRequestPermissionResult(permission: Permission, grantResult: Int, requestCode: Int) {
        android.util.Log.i("GMate", "권한 결과 $permission=${if (grantResult == Permission.GRANTED) "허용" else "거부"}")
        // 설정 권한을 허용받으면 그동안 못 넘긴 설정을 바로 적용한다.
        if (permission == Permission.SETTINGS && grantResult == Permission.GRANTED) applyPendingSettings()
    }

    /**
     * 이 앱을 temi의 키오스크 앱으로 만든다.
     *
     * 키오스크가 아니면 사람이 다가올 때(GreetModeActivity)나 홈 복귀 때 temi 런처가
     * 앞으로 올라와 G-Mate가 가려져, 앱이 꺼진 것처럼 보인다(프로세스는 살아 있다).
     */
    private fun becomeKioskApp() {
        try {
            if (!robot.isSelectedKioskApp()) robot.requestToBeKioskApp()
            if (!robot.isKioskModeOn()) robot.setKioskModeOn(true)
            // 이동할 때 temi가 덮어 띄우는 "어디로 이동합니다" 화면을 끈다(앱 UI를 보여 준다).
            robot.toggleNavigationBillboard(false)
            // 일정 시간이 지나면 temi가 대기(화면 꺼짐) 모드로 들어가지 않게 한다.
            robot.enableStandBy(false)
            // 상단 바(전원, 설정 메뉴 등)를 접어 둔다. 인자 이름은 completely이고 false(기본값)는
            // 완전히 없애지 않고 접힌 상태로 두는 것이다(SDK 1.138.0 jar 확인).
            robot.hideTopBar(false)
            android.util.Log.i("GMate", "kiosk=${robot.isSelectedKioskApp()} standBy=${robot.isStandByOn()}")
        } catch (t: Throwable) {
            android.util.Log.w("GMate", "키오스크 설정 실패: ${t.javaClass.simpleName}: ${t.message}")
        }
    }

    override fun onTtsStatusChanged(ttsRequest: TtsRequest) {
        val status = when (ttsRequest.status) {
            TtsRequest.Status.STARTED -> "started"
            TtsRequest.Status.COMPLETED -> "completed"
            TtsRequest.Status.ERROR, TtsRequest.Status.NOT_ALLOWED -> "error"
            TtsRequest.Status.CANCELED -> "cancelled"
            else -> return // PENDING, PROCESSING은 Dart에 알리지 않는다.
        }
        emit(mapOf("type" to "ttsStatus", "text" to ttsRequest.speech, "status" to status))
    }

    override fun onAsrResult(asrResult: String, sttLanguage: SttLanguage) {
        // 앱이 말을 직접 처리하므로(OVERRIDE_NLU) temi 기본 대화가 이어지지 않게 끝낸다.
        robot.finishConversation()
        emit(mapOf("type" to "asrResult", "text" to asrResult))
    }

    override fun onConversationStatusChanged(status: Int, text: String) {
        val name = when (status) {
            OnConversationStatusChangedListener.IDLE -> "idle"
            OnConversationStatusChangedListener.LISTENING -> "listening"
            OnConversationStatusChangedListener.THINKING -> "thinking"
            OnConversationStatusChangedListener.SPEAKING -> "speaking"
            else -> return
        }
        emit(mapOf("type" to "conversationStatus", "status" to name))
    }

    /**
     * 시퀀스의 이동 단계가 시작될 때 temi가 덮어 띄우는 "가는 중입니다" 화면을 다시 끈다.
     * 키오스크가 될 때 한 번 껐어도 이동마다 다시 뜰 수 있어서 재생 상태·단계가 바뀔 때마다 끈다.
     */
    private fun hideNavigationBillboard() {
        try {
            robot.toggleNavigationBillboard(false)
        } catch (t: Throwable) {
            android.util.Log.w("GMate", "이동 안내 화면 끄기 실패: ${t.javaClass.simpleName}: ${t.message}")
        }
    }

    override fun onSequencePlayStatusChanged(status: Int, sequenceId: String?) {
        val name = when (status) {
            OnSequencePlayStatusChangedListener.IDLE -> "idle"
            OnSequencePlayStatusChangedListener.PREPARING -> "preparing"
            OnSequencePlayStatusChangedListener.PLAYING -> "playing"
            OnSequencePlayStatusChangedListener.ERROR -> "error"
            else -> return
        }
        if (status == OnSequencePlayStatusChangedListener.PREPARING ||
            status == OnSequencePlayStatusChangedListener.PLAYING
        ) {
            hideNavigationBillboard()
        }
        emit(mapOf("type" to "sequenceStatus", "id" to (sequenceId ?: ""), "status" to name))
    }

    override fun onSequenceStepChanged(sequenceId: String, step: Int, totalSteps: Int) {
        hideNavigationBillboard()
        emit(
            mapOf(
                "type" to "sequenceStep",
                "id" to sequenceId,
                "step" to step,
                "totalSteps" to totalSteps,
            ),
        )
    }

    /** `{"type": ...}` 형태의 이벤트를 Dart로 보낸다. temi 콜백 스레드와 상관없이 메인 스레드에서 보낸다. */
    private fun emit(event: Map<String, Any?>) {
        mainHandler.post { eventSink?.success(event) }
    }

    private fun MethodCall.requireKey(): String =
        argument<String>("key") ?: throw IllegalArgumentException("key가 없습니다")

    fun dispose() {
        detach()
        methodChannel.setMethodCallHandler(null)
        eventChannel.setStreamHandler(null)
        eventSink = null
    }

    private companion object {
        const val NOT_READY = "NOT_READY"
        const val BAD_ARGUMENT = "BAD_ARGUMENT"
        const val NO_PERMISSION = "NO_PERMISSION"
        const val SEQUENCE_PERMISSION_REQUEST = 1001
        const val SETTINGS_PERMISSION_REQUEST = 1002
    }
}
