package com.gmate.g_mate

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Matrix
import android.graphics.Paint
import android.graphics.RectF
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
            if (requestPermission(Permission.MAP)) Thread { try { buildMap() } catch (t: Throwable) { android.util.Log.w("GMateMap", "probe 실패 ${t.message}") } }.start()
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
     * 통행 가능한 칸을 둘러싼 직사각형의 넓이가 가장 작아지는 각도(도, 이미지에서 시계 방향이 +)를 구한다.
     * 건물 복도 방향에 맞춰 돌리려는 것이며, 돌린 결과가 세로로 길면 90도를 더해 가로로 길게 한다.
     * 자른 이미지 좌표(x는 열, y는 위에서부터의 행)로 계산한다.
     */
    private fun principalAngleDegrees(kinds: ByteArray, rows: Int, cols: Int, minC: Int, maxC: Int, minR: Int, maxR: Int): Float {
        val xs = ArrayList<Float>()
        val ys = ArrayList<Float>()
        var r = minR
        while (r <= maxR) {
            var c = minC
            while (c <= maxC) {
                if (kinds[r * cols + c].toInt() == CELL_FREE) {
                    xs.add((c - minC).toFloat())
                    ys.add((maxR - r).toFloat())
                }
                c += 6
            }
            r += 6
        }
        if (xs.size < 2) return 0f
        var bestAngle = 0
        var bestArea = Double.MAX_VALUE
        for (deg in 0 until 90) {
            val rad = Math.toRadians(deg.toDouble())
            val cos = Math.cos(rad)
            val sin = Math.sin(rad)
            var minX = Double.MAX_VALUE
            var maxX = -Double.MAX_VALUE
            var minY = Double.MAX_VALUE
            var maxY = -Double.MAX_VALUE
            for (i in xs.indices) {
                val x = xs[i] * cos + ys[i] * sin
                val y = -xs[i] * sin + ys[i] * cos
                if (x < minX) minX = x
                if (x > maxX) maxX = x
                if (y < minY) minY = y
                if (y > maxY) maxY = y
            }
            val w = maxX - minX
            val h = maxY - minY
            if (w * h < bestArea) {
                bestArea = w * h
                bestAngle = deg
            }
        }
        // 복도 방향에 맞는 돌림은 90도 간격으로 네 가지다. 학교 배치도(본관이 위, 금봉관이 왼쪽,
        // 동행관이 오른쪽)와 같은 방향이 되도록 목표 돌림에 가장 가까운 것을 고른다.
        var best = 0f
        var bestDistance = Float.MAX_VALUE
        for (k in 0 until 4) {
            val angle = (bestAngle - 90 * k).toFloat()
            // 적용되는 돌림(시계 방향)은 -angle 이다.
            var diff = ((-angle - TARGET_ROTATION_DEGREES) % 360 + 540) % 360 - 180
            diff = Math.abs(diff)
            if (diff < bestDistance) {
                bestDistance = diff
                best = angle
            }
        }
        return best
    }

    /**
     * 통행 영역을 매끈하게 다듬고 벽을 통행 영역 둘레의 일정한 굵기 선으로 다시 만든다.
     *
     * 닫기(작은 구멍·틈 메우기)와 열기(좁은 돌기 지우기)로 통행 영역의 울퉁불퉁함과 안쪽의 얇은
     * 벽 조각을 없애고, 그 뒤 남은 작은 통행 덩어리를 지운 다음, 통행 영역 바깥 둘레를 벽으로 칠한다.
     */
    private fun smoothFloor(kinds: ByteArray, rows: Int, cols: Int) {
        var floor = ByteArray(kinds.size) { if (kinds[it].toInt() == CELL_FREE) 1 else 0 }
        floor = erodeBox(dilateBox(floor, rows, cols, CLOSE_RADIUS), rows, cols, CLOSE_RADIUS)
        floor = dilateBox(erodeBox(floor, rows, cols, OPEN_RADIUS), rows, cols, OPEN_RADIUS)
        val outer = dilateBox(floor, rows, cols, WALL_WIDTH)
        for (i in kinds.indices) {
            kinds[i] = when {
                floor[i].toInt() == 1 -> CELL_FREE
                outer[i].toInt() == 1 -> CELL_WALL
                else -> CELL_UNKNOWN
            }.toByte()
        }
        removeSmallBlobs(kinds, rows, cols, CELL_FREE, MIN_FREE_CELLS, false)
        // 지워진 통행 덩어리 둘레의 벽 고리도 함께 지운다.
        removeSmallBlobs(kinds, rows, cols, CELL_WALL, MIN_WALL_CELLS, true)
    }

    /** [mask]의 1인 칸을 가로세로 [radius]칸씩 넓힌다 (정사각 구조 요소). */
    private fun dilateBox(mask: ByteArray, rows: Int, cols: Int, radius: Int): ByteArray {
        // 가로: 각 행에서 창 안에 1이 하나라도 있으면 1.
        val horizontal = ByteArray(mask.size)
        val prefix = IntArray(cols + 1)
        for (r in 0 until rows) {
            val base = r * cols
            for (c in 0 until cols) prefix[c + 1] = prefix[c] + mask[base + c]
            for (c in 0 until cols) {
                val lo = (c - radius).coerceAtLeast(0)
                val hi = (c + radius).coerceAtMost(cols - 1)
                if (prefix[hi + 1] - prefix[lo] > 0) horizontal[base + c] = 1
            }
        }
        // 세로: 열마다 창 안 합을 굴리며 구한다.
        val out = ByteArray(mask.size)
        val sum = IntArray(cols)
        for (r in 0..minOf(radius, rows - 1)) {
            for (c in 0 until cols) sum[c] += horizontal[r * cols + c]
        }
        for (r in 0 until rows) {
            for (c in 0 until cols) if (sum[c] > 0) out[r * cols + c] = 1
            val add = r + radius + 1
            val remove = r - radius
            if (add < rows) for (c in 0 until cols) sum[c] += horizontal[add * cols + c]
            if (remove >= 0) for (c in 0 until cols) sum[c] -= horizontal[remove * cols + c]
        }
        return out
    }

    /** [mask]의 1인 칸을 가로세로 [radius]칸씩 줄인다 (가장자리 밖은 0으로 본다). */
    private fun erodeBox(mask: ByteArray, rows: Int, cols: Int, radius: Int): ByteArray {
        val inverted = ByteArray(mask.size) { (1 - mask[it]).toByte() }
        val grown = dilateBox(inverted, rows, cols, radius)
        return ByteArray(mask.size) { (1 - grown[it]).toByte() }
    }

    /**
     * [kinds]에서 [target] 종류 칸이 이어진 덩어리 중 [minSize]칸보다 작은 것을 모름으로 지운다.
     * [eightWay]면 대각선도 이어진 것으로 본다 (벽은 대각선으로 이어진 선이 많다).
     */
    private fun removeSmallBlobs(kinds: ByteArray, rows: Int, cols: Int, target: Int, minSize: Int, eightWay: Boolean) {
        val visited = BooleanArray(kinds.size)
        val queue = IntArray(kinds.size)
        val t = target.toByte()
        for (start in kinds.indices) {
            if (visited[start] || kinds[start] != t) continue
            var head = 0
            var tail = 0
            queue[tail++] = start
            visited[start] = true
            while (head < tail) {
                val i = queue[head++]
                val r = i / cols
                val c = i % cols
                for (dr in -1..1) {
                    for (dc in -1..1) {
                        if (dr == 0 && dc == 0) continue
                        if (!eightWay && dr != 0 && dc != 0) continue
                        val nr = r + dr
                        val nc = c + dc
                        if (nr < 0 || nr >= rows || nc < 0 || nc >= cols) continue
                        val j = nr * cols + nc
                        if (!visited[j] && kinds[j] == t) {
                            visited[j] = true
                            queue[tail++] = j
                        }
                    }
                }
            }
            if (tail < minSize) {
                for (k in 0 until tail) kinds[queue[k]] = CELL_UNKNOWN.toByte()
            }
        }
    }

    /**
     * temi 내장 지도를 앱 디자인에 맞게 가공한 이미지로 돌려준다.
     *
     * 지도 격자에서 통행 가능한 곳은 흰색, 벽은 남색, 아직 탐색하지 않은 곳은 투명으로 칠하고,
     * 탐색한 영역만 잘라 PNG로 만든다. 로봇 좌표(m)를 이미지 픽셀로 바꾸는 데 필요한 값
     * (해상도, 원점, 자른 위치, 전체 행 수)을 함께 보낸다. 지도를 못 읽으면 null.
     */
    private fun buildMap(): Map<String, Any?>? {
        if (!requestPermission(Permission.MAP)) {
            android.util.Log.w("GMateMap", "지도 권한이 없어 지도를 읽지 못함")
            return null
        }
        val model = robot.getMapData()
        if (model == null) {
            android.util.Log.w("GMateMap", "getMapData가 null")
            return null
        }
        val image = model.mapImage
        val info = model.mapInfo
        val rows = image.rows
        val cols = image.cols
        val data = image.data
        android.util.Log.i("GMateMap", "격자 rows=$rows cols=$cols 데이터=${data.size} dt=${image.dt} 최소=${data.minOrNull()} 최대=${data.maxOrNull()}")
        if (rows <= 0 || cols <= 0 || data.size < rows * cols) {
            android.util.Log.w("GMateMap", "격자 크기가 맞지 않음")
            return null
        }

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

        // 칸 종류를 한 번 정해 두고, 작은 덩어리(점 잡음)는 모름으로 지운다.
        val kinds = ByteArray(rows * cols) { kind(data[it]).toByte() }
        removeSmallBlobs(kinds, rows, cols, CELL_WALL, MIN_WALL_CELLS, true)
        removeSmallBlobs(kinds, rows, cols, CELL_FREE, MIN_FREE_CELLS, false)
        smoothFloor(kinds, rows, cols)

        // 남은 칸(통행 또는 벽)이 있는 범위만 잘라 낸다. 데이터 첫 행이 맨 아래(y 최소)라서 위아래를 뒤집는다.
        var minC = cols
        var maxC = -1
        var minR = rows
        var maxR = -1
        for (r in 0 until rows) {
            for (c in 0 until cols) {
                if (kinds[r * cols + c].toInt() != CELL_UNKNOWN) {
                    if (c < minC) minC = c
                    if (c > maxC) maxC = c
                    if (r < minR) minR = r
                    if (r > maxR) maxR = r
                }
            }
        }
        if (maxC < 0) {
            android.util.Log.w("GMateMap", "탐색한 칸이 없음")
            return null
        }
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
                pixels[br * width + (c - minC)] = when (kinds[r * cols + c].toInt()) {
                    CELL_FREE -> COLOR_FREE
                    CELL_WALL -> COLOR_WALL
                    else -> COLOR_UNKNOWN
                }
            }
        }
        val source = Bitmap.createBitmap(pixels, width, height, Bitmap.Config.ARGB_8888)

        // 건물이 비스듬히 놓여 있어 통행 영역의 긴 방향이 가로가 되게 돌리고, 절반 크기로 줄여
        // 가장자리를 부드럽게 한다. 돌린 뒤 비는 둘레는 잘라 낸다.
        val angle = principalAngleDegrees(kinds, rows, cols, minC, maxC, minR, maxR)
        val matrix = Matrix().apply {
            postTranslate(-width / 2f, -height / 2f)
            postRotate(-angle)
            postScale(OUTPUT_SCALE, OUTPUT_SCALE)
        }
        // 위 변환은 이미지 가운데를 원점으로 하므로, 같은 변환을 가운데 기준으로 적용해 범위를 구한다.
        val centered = RectF(-width / 2f, -height / 2f, width / 2f, height / 2f)
        val rotatedBounds = RectF()
        Matrix().apply {
            postRotate(-angle)
            postScale(OUTPUT_SCALE, OUTPUT_SCALE)
        }.mapRect(rotatedBounds, centered)
        val outW = Math.ceil(rotatedBounds.width().toDouble()).toInt().coerceAtLeast(1)
        val outH = Math.ceil(rotatedBounds.height().toDouble()).toInt().coerceAtLeast(1)
        matrix.postTranslate(-rotatedBounds.left, -rotatedBounds.top)
        val drawn = Bitmap.createBitmap(outW, outH, Bitmap.Config.ARGB_8888)
        Canvas(drawn).drawBitmap(source, matrix, Paint(Paint.FILTER_BITMAP_FLAG or Paint.ANTI_ALIAS_FLAG))
        source.recycle()

        // 돌린 뒤 둘레에 남은 빈 곳(투명)을 잘라 내고, 잘라 낸 만큼 변환도 옮긴다.
        val out = IntArray(outW * outH)
        drawn.getPixels(out, 0, outW, 0, 0, outW, outH)
        var left = outW
        var right = -1
        var top = outH
        var bottom = -1
        for (y in 0 until outH) {
            for (x in 0 until outW) {
                if ((out[y * outW + x] ushr 24) != 0) {
                    if (x < left) left = x
                    if (x > right) right = x
                    if (y < top) top = y
                    if (y > bottom) bottom = y
                }
            }
        }
        if (right < 0) {
            drawn.recycle()
            return null
        }
        left = (left - CROP_MARGIN).coerceAtLeast(0)
        top = (top - CROP_MARGIN).coerceAtLeast(0)
        right = (right + CROP_MARGIN).coerceAtMost(outW - 1)
        bottom = (bottom + CROP_MARGIN).coerceAtMost(outH - 1)
        val bitmap = Bitmap.createBitmap(drawn, left, top, right - left + 1, bottom - top + 1)
        drawn.recycle()
        matrix.postTranslate(-left.toFloat(), -top.toFloat())
        val m = FloatArray(9).also { matrix.getValues(it) }
        val png = ByteArrayOutputStream().also { bitmap.compress(Bitmap.CompressFormat.PNG, 100, it) }.toByteArray()
        val outWidth = bitmap.width
        val outHeight = bitmap.height
        bitmap.recycle()
        // 저장 위치는 현재 층의 위치 목록에서 이름·좌표를 읽는다 (지도 레이어에는 이름이 없다).
        val locations = (try { robot.getCurrentFloor()?.locations } catch (t: Throwable) { null } ?: emptyList()).map {
            mapOf("name" to it.name, "x" to it.x, "y" to it.y)
        }
        android.util.Log.i(
            "GMateMap",
            "지도 ${cols}x$rows → 잘라 ${width}x$height → 돌려 ${outWidth}x$outHeight(각도 $angle), 해상도=${info.resolution}, 원점=(${info.originX},${info.originY}), 격자=${if (occupancy) "점유" else "회색조"}, 위치 ${locations.size}개 ${locations.map { "${it["name"]}(${it["x"]},${it["y"]})" }}",
        )
        // 이미지 위쪽 행 = 데이터 maxR 행. 변환에 쓸 위쪽 행 번호를 함께 보낸다.
        return mapOf(
            "png" to png,
            "width" to outWidth,
            "height" to outHeight,
            // 잘라 낸 격자 픽셀 (x, y)를 돌린 이미지 픽셀로: x' = a*x + b*y + tx, y' = c*x + d*y + ty
            "a" to m[Matrix.MSCALE_X].toDouble(),
            "b" to m[Matrix.MSKEW_X].toDouble(),
            "tx" to m[Matrix.MTRANS_X].toDouble(),
            "c" to m[Matrix.MSKEW_Y].toDouble(),
            "d" to m[Matrix.MSCALE_Y].toDouble(),
            "ty" to m[Matrix.MTRANS_Y].toDouble(),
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
    private fun requestSequencePermission(): Boolean = requestPermission(Permission.SEQUENCE)

    /** temi 권한이 없으면 허용 요청을 띄우고, 이미 허용돼 있으면 true. */
    private fun requestPermission(permission: Permission): Boolean {
        return try {
            val granted = robot.checkSelfPermission(permission) == Permission.GRANTED
            if (!granted) robot.requestPermissions(listOf(permission), PERMISSION_REQUEST)
            android.util.Log.i("GMate", "$permission 권한 허용=$granted")
            granted
        } catch (t: Throwable) {
            android.util.Log.w("GMate", "$permission 권한 확인 실패: ${t.javaClass.simpleName}: ${t.message}")
            false
        }
    }

    /** 이미지 키를 센터가 서명한 주소로 바꾼다. 네트워크가 없거나 실패하면 빈 맵(화면은 빈 면을 씀). */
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
        const val PERMISSION_REQUEST = 1001
        const val POSITION_INTERVAL_MS = 200L

        const val CELL_UNKNOWN = 0
        const val CELL_FREE = 1
        const val CELL_WALL = 2

        /** 탐색한 영역을 자를 때 둘레에 남기는 칸 수. */
        const val CROP_MARGIN = 3

        /** 가공한 이미지를 격자 대비 줄이는 비율. */
        const val OUTPUT_SCALE = 0.5f

        /**
         * 지도 위쪽 방향을 정하는 돌림(시계 방향 도). temi 좌표(y가 위)를 학교 배치도 방향
         * (본관이 위, 금봉관이 왼쪽, 동행관이 오른쪽)으로 놓으려면 지도를 이만큼 돌려야 한다.
         * 저장 위치 20곳의 좌표를 배치도 좌표에 맞춰 구한 값(약 128~138도)의 평균이다.
         */
        const val TARGET_ROTATION_DEGREES = 133f

        /** 이보다 작은 벽 덩어리(약 2m)와 통행 덩어리(약 1m²)는 잡음으로 보고 지운다. */
        const val MIN_WALL_CELLS = 40
        const val MIN_FREE_CELLS = 400

        /** 통행 영역 다듬기: 메우는 구멍 크기, 지우는 돌기 크기, 벽 굵기 (칸, 5cm). */
        const val CLOSE_RADIUS = 4
        const val OPEN_RADIUS = 3
        const val WALL_WIDTH = 4

        const val COLOR_FREE = 0xFFFFFFFF.toInt()
        const val COLOR_WALL = 0xFF1B2A4D.toInt()
        const val COLOR_UNKNOWN = 0x00000000
    }
}
