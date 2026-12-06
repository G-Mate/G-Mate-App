package com.gmate.g_mate

import android.graphics.Bitmap
import android.os.Handler
import android.os.Looper
import com.robotemi.sdk.Robot
import com.robotemi.sdk.SttLanguage
import com.robotemi.sdk.TtsRequest
import com.robotemi.sdk.constants.HomeScreenMode
import com.robotemi.sdk.constants.SequenceCommand
import com.robotemi.sdk.listeners.OnConversationStatusChangedListener
import com.robotemi.sdk.listeners.OnRobotReadyListener
import com.robotemi.sdk.permission.OnRequestPermissionResultListener
import com.robotemi.sdk.permission.Permission
import com.robotemi.sdk.sequence.OnSequencePlayStatusChangedListener
import com.robotemi.sdk.navigation.listener.OnCurrentPositionChangedListener
import com.robotemi.sdk.navigation.model.Position
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream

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
    OnCurrentPositionChangedListener,
    Robot.AsrListener,
    Robot.TtsListener {

    private val methodChannel = MethodChannel(messenger, RobotChannels.METHOD)
    private val eventChannel = EventChannel(messenger, RobotChannels.EVENTS)
    private val mainHandler = Handler(Looper.getMainLooper())
    private val robot: Robot = Robot.getInstance()
    private var eventSink: EventChannel.EventSink? = null

    /** `onRobotReady(true)`를 받았는지. false면 temi SDK를 부르지 않는다. */
    private var isReady = false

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
        robot.addOnCurrentPositionChangedListener(this)
    }

    /** 화면이 가려질 때(Activity onStop) temi 리스너를 뗀다. */
    fun detach() {
        robot.removeOnRobotReadyListener(this)
        robot.removeTtsListener(this)
        robot.removeAsrListener(this)
        robot.removeOnConversationStatusChangedListener(this)
        robot.removeOnSequencePlayStatusChangedListener(this)
        robot.removeOnRequestPermissionResultListener(this)
        robot.removeOnCurrentPositionChangedListener(this)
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
            "getMap" -> {
                // 격자를 이미지로 바꾸는 데 시간이 걸려 메인 스레드를 막지 않게 따로 돌린다.
                Thread {
                    val response: Any? = try {
                        buildMap()
                    } catch (t: Throwable) {
                        android.util.Log.w("GMateMap", "지도 읽기 실패: ${t.javaClass.simpleName}: ${t.message}")
                        null
                    }
                    mainHandler.post { result.success(response) }
                }.start()
            }
            "playSequence" -> {
                val id = call.argument<String>("id")
                if (id == null) {
                    result.error(BAD_ARGUMENT, "id가 없습니다", null)
                    return
                }
                // withoutUI=true: temi의 시퀀스 재생 화면을 띄우지 않고 앱 화면을 그대로 둔다.
                robot.playSequence(id, true)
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
        }
        emit(mapOf("type" to "robotReady", "isReady" to isReady))
    }

    private var lastPositionAt = 0L

    override fun onCurrentPositionChanged(position: Position) {
        // 위치는 자주 오므로 0.2초에 한 번만 Dart로 보낸다.
        val now = System.currentTimeMillis()
        if (now - lastPositionAt < POSITION_INTERVAL_MS) return
        lastPositionAt = now
        emit(mapOf("type" to "position", "x" to position.x, "y" to position.y, "yaw" to position.yaw))
    }

    /**
     * temi 내장 지도를 앱 디자인에 맞게 가공한 이미지로 돌려준다.
     *
     * 지도 격자에서 통행 가능한 곳은 흰색, 벽은 남색, 아직 탐색하지 않은 곳은 투명으로 칠하고,
     * 탐색한 영역만 잘라 PNG로 만든다. 로봇 좌표(m)를 이미지 픽셀로 바꾸는 데 필요한 값
     * (해상도, 원점, 자른 위치, 전체 행 수)을 함께 보낸다. 지도를 못 읽으면 null.
     */
    private fun buildMap(): Map<String, Any?>? {
        val model = robot.getMapData() ?: return null
        val image = model.mapImage
        val info = model.mapInfo
        val rows = image.rows
        val cols = image.cols
        val data = image.data
        if (rows <= 0 || cols <= 0 || data.size < rows * cols) return null

        // 격자 값의 쓰임은 두 가지가 흔하다: 점유 확률(-1 모름, 0 빈 곳, 100 벽)과
        // 회색조 이미지(0 벽, 254 빈 곳, 205 모름). 값 범위로 가른다.
        val occupancy = (data.minOrNull() ?: 0) < 0 || (data.maxOrNull() ?: 0) <= 100
        fun kind(v: Int): Int = if (occupancy) {
            when {
                v < 0 -> CELL_UNKNOWN
                v <= 19 -> CELL_FREE
                v >= 65 -> CELL_WALL
                else -> CELL_UNKNOWN
            }
        } else {
            when {
                v >= 250 -> CELL_FREE
                v <= 50 -> CELL_WALL
                else -> CELL_UNKNOWN
            }
        }

        // 탐색한 칸(통행 또는 벽)이 있는 범위만 잘라 낸다. 데이터 첫 행이 맨 아래(y 최소)라서 위아래를 뒤집는다.
        var minC = cols
        var maxC = -1
        var minR = rows
        var maxR = -1
        for (r in 0 until rows) {
            for (c in 0 until cols) {
                if (kind(data[r * cols + c]) != CELL_UNKNOWN) {
                    if (c < minC) minC = c
                    if (c > maxC) maxC = c
                    if (r < minR) minR = r
                    if (r > maxR) maxR = r
                }
            }
        }
        if (maxC < 0) return null
        minC = (minC - CROP_MARGIN).coerceAtLeast(0)
        maxC = (maxC + CROP_MARGIN).coerceAtMost(cols - 1)
        minR = (minR - CROP_MARGIN).coerceAtLeast(0)
        maxR = (maxR + CROP_MARGIN).coerceAtMost(rows - 1)

        val width = maxC - minC + 1
        val height = maxR - minR + 1
        val pixels = IntArray(width * height)
        for (br in 0 until height) {
            // 이미지 위쪽 행이 데이터의 위쪽(큰 r)이 되도록 뒤집는다.
            val r = maxR - br
            for (c in minC..maxC) {
                pixels[br * width + (c - minC)] = when (kind(data[r * cols + c])) {
                    CELL_FREE -> COLOR_FREE
                    CELL_WALL -> COLOR_WALL
                    else -> COLOR_UNKNOWN
                }
            }
        }
        val bitmap = Bitmap.createBitmap(pixels, width, height, Bitmap.Config.ARGB_8888)
        val png = ByteArrayOutputStream().also { bitmap.compress(Bitmap.CompressFormat.PNG, 100, it) }.toByteArray()
        bitmap.recycle()

        val locations = (model.locations ?: emptyList()).mapNotNull { layer ->
            val pose = layer.layerPoses?.firstOrNull() ?: return@mapNotNull null
            mapOf("name" to (layer.layerData ?: ""), "x" to pose.x, "y" to pose.y)
        }
        android.util.Log.i(
            "GMateMap",
            "지도 ${cols}x$rows → 잘라 ${width}x$height, 해상도=${info.resolution}, 원점=(${info.originX},${info.originY}), 격자=${if (occupancy) "점유" else "회색조"}, 위치 ${locations.size}개",
        )
        // 이미지 위쪽 행 = 데이터 maxR 행. 변환에 쓸 위쪽 행 번호를 함께 보낸다.
        return mapOf(
            "png" to png,
            "width" to width,
            "height" to height,
            "resolution" to info.resolution,
            "originX" to info.originX,
            "originY" to info.originY,
            "cropLeft" to minC,
            "topRow" to maxR,
            "locations" to locations,
        )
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
            // 상단 바(전원, 설정 메뉴 등)가 앱 UI 위에 보여 방문객이 누르지 않게 숨긴다.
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
        const val SEQUENCE_PERMISSION_REQUEST = 1001
        const val POSITION_INTERVAL_MS = 200L

        const val CELL_UNKNOWN = 0
        const val CELL_FREE = 1
        const val CELL_WALL = 2

        /** 탐색한 영역을 자를 때 둘레에 남기는 칸 수. */
        const val CROP_MARGIN = 3

        const val COLOR_FREE = 0xFFFFFFFF.toInt()
        const val COLOR_WALL = 0xFF1B2A4D.toInt()
        const val COLOR_UNKNOWN = 0x00000000
    }
}
