package pt.playeriptv.player_iptv

import android.net.NetworkCapabilities
import android.net.ConnectivityManager
import android.Manifest
import android.app.ActivityManager
import android.content.ActivityNotFoundException
import android.content.BroadcastReceiver
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.media.AudioManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.os.StatFs
import android.provider.MediaStore
import android.provider.Settings
import android.view.Display
import android.view.WindowManager
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.android.RenderMode
import io.flutter.embedding.android.TransparencyMode
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.renderer.FlutterRenderer
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private var pedidoPermissao: (() -> Unit)? = null
    private var falhaPermissao: (() -> Unit)? = null
    private var reprodutorExo: ReprodutorExo? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        // A textura do vídeo (SurfaceProducer do media_kit_video) passa a SurfaceTexture também no
        // API 29+. O ImageReader que o Flutter usaria lá não aplica o recorte que o MediaCodec põe em
        // cada imagem (handlesCropAndRotation() = false): mostrava o buffer inteiro do descodificador,
        // com as linhas de alinhamento a zeros (verde) no fundo, em canais 720p/576 (e HEVC). Na
        // SurfaceTexture o recorte vai na matriz da textura. Só com o Impeller em OpenGL ES (manifesto).
        // Tem de ser antes do super.onCreate: o motor e os plugins arrancam lá.
        FlutterRenderer.debugForceSurfaceProducerGlTextures = true
        super.onCreate(savedInstanceState)
    }

    // Motor ExoPlayer: o vídeo desenha-se num SurfaceView por baixo da interface. Para se ver, a
    // FlutterView é sempre transparente: o FlutterSurfaceView fica com formato TRANSPARENT e
    // setZOrderOnTop(true) (por cima da janela), e o SurfaceView do vídeo, com a ordem normal, fica
    // por trás da janela. A transparência só se escolhe ao criar a FlutterView, por isso é fixa;
    // a app pinta o seu fundo opaco em Flutter. O fundo da janela (tema) não muda.
    override fun getRenderMode(): RenderMode = RenderMode.surface

    override fun getTransparencyMode(): TransparencyMode = TransparencyMode.transparent

    override fun onPause() {
        // em ecrã dividido/PiP a app continua à vista: não pausa
        if (!(Build.VERSION.SDK_INT >= Build.VERSION_CODES.N && isInMultiWindowMode)) reprodutorExo?.aoPausar()
        super.onPause()
    }

    override fun onStop() {
        reprodutorExo?.aoPausar()
        super.onStop()
    }

    override fun onResume() {
        super.onResume()
        reprodutorExo?.aoRetomar()
    }

    override fun onDestroy() {
        reprodutorExo?.destruir()
        reprodutorExo = null
        super.onDestroy()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Motor ExoPlayer (Media3): canais player_iptv/exo e player_iptv/exo/eventos
        reprodutorExo?.destruir()
        reprodutorExo = ReprodutorExo(this, flutterEngine.dartExecutor.binaryMessenger)
        // "eTv": Android TV (leanback) ou sem ecrã tátil -> o realce do foco fica sempre ligado
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "player_iptv/tv").setMethodCallHandler { call, result ->
            if (call.method == "eTv") {
                val pm = packageManager
                result.success(
                    pm.hasSystemFeature(PackageManager.FEATURE_LEANBACK) ||
                        !pm.hasSystemFeature(PackageManager.FEATURE_TOUCHSCREEN)
                )
            } else if (call.method == "fraco") {
                // pouca memória (boxes e sticks de 1 GB): sem vídeo no destaque de Ver TV
                val am = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
                val m = ActivityManager.MemoryInfo().also { am.getMemoryInfo(it) }
                result.success(am.isLowRamDevice || m.totalMem < 1_600_000_000L)
            } else {
                result.notImplemented()
            }
        }
        // Taxa de atualização do ecrã (Android TV / Fire TV): o player pede o modo que combina com
        // o fps do canal (50 fps -> 50 Hz) e repõe-no ao sair. Usa preferredDisplayModeId (API 23+),
        // que muda mesmo de modo; o Surface.setFrameRate (API 30+) só pede trocas sem corte, e
        // 60 -> 50 Hz quase nunca o é numa TV, por isso não serviria.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "player_iptv/ecra").setMethodCallHandler { call, result ->
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
                result.success(null)
                return@setMethodCallHandler
            }
            val ecra = ecraAtual()
            if (ecra == null) {
                result.success(null)
                return@setMethodCallHandler
            }
            when (call.method) {
                "taxas" -> {
                    val atual = ecra.mode
                    result.success(
                        mapOf(
                            "atual" to atual.refreshRate.toDouble(),
                            "suportadas" to modosMesmaResolucao(ecra).map { it.refreshRate.toDouble() }.distinct()
                        )
                    )
                }
                "pedir" -> {
                    val hz = call.argument<Double>("hz") ?: 0.0
                    val modo = modosMesmaResolucao(ecra).minByOrNull { Math.abs(it.refreshRate - hz) }
                    if (modo == null || Math.abs(modo.refreshRate - hz) > 0.05) {
                        result.success(false)
                    } else {
                        window.attributes = window.attributes.apply { preferredDisplayModeId = modo.modeId }
                        result.success(true)
                    }
                }
                "repor" -> {
                    window.attributes = window.attributes.apply { preferredDisplayModeId = 0 }
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
        // Gestos do player no telemóvel: o volume da música muda sem a barra do sistema (flags 0) e o
        // brilho é só o desta janela (o do sistema não se toca; -1 volta ao do sistema)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "player_iptv/sistema").setMethodCallHandler { call, result ->
            val audio = getSystemService(Context.AUDIO_SERVICE) as AudioManager
            when (call.method) {
                "volume" -> result.success(
                    mapOf(
                        "atual" to audio.getStreamVolume(AudioManager.STREAM_MUSIC),
                        "max" to audio.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
                    )
                )
                "definirVolume" -> {
                    val max = audio.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
                    val indice = (call.argument<Int>("indice") ?: 0).coerceIn(0, max)
                    try {
                        audio.setStreamVolume(AudioManager.STREAM_MUSIC, indice, 0)
                        result.success(true)
                    } catch (e: SecurityException) {
                        // "Não incomodar" pode impedir a mudança
                        result.success(false)
                    }
                }
                "brilho" -> {
                    val janela = window.attributes.screenBrightness
                    if (janela >= 0f) {
                        result.success(janela.toDouble())
                    } else {
                        val sistema = Settings.System.getInt(contentResolver, Settings.System.SCREEN_BRIGHTNESS, 128)
                        result.success((sistema / 255.0).coerceIn(0.0, 1.0))
                    }
                }
                "definirBrilho" -> {
                    val v = call.argument<Double>("valor") ?: -1.0
                    window.attributes = window.attributes.apply {
                        screenBrightness =
                            if (v < 0) WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE else v.toFloat().coerceIn(0.01f, 1f)
                    }
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
        // Atualizar a app: os processadores do aparelho, a autorização para instalar e o instalador
        // do sistema com o APK descarregado (na cache, pasta atualizar/, ver caminhos_atualizar.xml)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "player_iptv/atualizar").setMethodCallHandler { call, result ->
            when (call.method) {
                "abis" -> result.success(Build.SUPPORTED_ABIS.toList())
                "podeInstalar" -> result.success(
                    Build.VERSION.SDK_INT < Build.VERSION_CODES.O || packageManager.canRequestPackageInstalls()
                )
                "pedirAutorizacao" -> {
                    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
                        result.success(true)
                    } else {
                        try {
                            startActivity(
                                Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:$packageName"))
                            )
                            result.success(true)
                        } catch (e: ActivityNotFoundException) {
                            // algumas TVs não têm este ecrã: a app explica onde se autoriza
                            result.success(false)
                        }
                    }
                }
                "abrirPagina" -> {
                    val url = call.argument<String>("url")
                    try {
                        startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                        result.success(true)
                    } catch (e: Exception) {
                        // Android TV sem browser: a app mostra o endereço
                        result.success(false)
                    }
                }
                "instalar" -> {
                    val caminho = call.argument<String>("caminho")
                    if (caminho == null) {
                        result.error("argumentos", "falta o caminho", null)
                        return@setMethodCallHandler
                    }
                    try {
                        val uri = FileProvider.getUriForFile(this, "$packageName.atualizar", File(caminho))
                        val intent = Intent(Intent.ACTION_VIEW).apply {
                            setDataAndType(uri, "application/vnd.android.package-archive")
                            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        startActivity(intent)
                        result.success(null)
                    } catch (e: Exception) {
                        result.error("instalar", e.message, null)
                    }
                }
                else -> result.notImplemented()
            }
        }
        // Poupar dados móveis: a ligação ativa é por dados móveis, ou uma rede limitada (a cobrar por MB)?
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "player_iptv/rede").setMethodCallHandler { call, result ->
            when (call.method) {
                "ligacao" -> {
                    val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
                    val movel = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        cm.getNetworkCapabilities(cm.activeNetwork)
                            ?.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) == true
                    } else {
                        @Suppress("DEPRECATION")
                        cm.activeNetworkInfo?.type == ConnectivityManager.TYPE_MOBILE
                    }
                    result.success(mapOf("movel" to movel, "limitada" to cm.isActiveNetworkMetered))
                }
                else -> result.notImplemented()
            }
        }
        // O volume da música mudou (teclas do aparelho, gestos, outra app): o player acompanha-o
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "player_iptv/sistema_volume").setStreamHandler(
            object : EventChannel.StreamHandler {
                private var recetor: BroadcastReceiver? = null

                override fun onListen(argumentos: Any?, destino: EventChannel.EventSink) {
                    val audio = getSystemService(Context.AUDIO_SERVICE) as AudioManager
                    fun enviar() = destino.success(
                        mapOf(
                            "atual" to audio.getStreamVolume(AudioManager.STREAM_MUSIC),
                            "max" to audio.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
                        )
                    )
                    val r = object : BroadcastReceiver() {
                        override fun onReceive(c: Context?, i: Intent?) = enviar()
                    }
                    val filtro = IntentFilter("android.media.VOLUME_CHANGED_ACTION")
                    // uma emissão do sistema chega na mesma a um recetor não exportado
                    if (Build.VERSION.SDK_INT >= 33) {
                        registerReceiver(r, filtro, Context.RECEIVER_NOT_EXPORTED)
                    } else {
                        registerReceiver(r, filtro)
                    }
                    recetor = r
                    enviar()
                }

                override fun onCancel(argumentos: Any?) {
                    recetor?.let {
                        try {
                            unregisterReceiver(it)
                        } catch (e: IllegalArgumentException) {
                            // já não estava registado
                        }
                    }
                    recetor = null
                }
            }
        )
        // Guardar em Transferências (telemóvel e TV): MediaStore no Android 10+, pasta pública no 9-
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "player_iptv/ficheiros").setMethodCallHandler { call, result ->
            when (call.method) {
                "existentes" -> comPermissao(result) {
                    try {
                        result.success(listarExistentes())
                    } catch (e: Exception) {
                        result.error("io", e.message, null)
                    }
                }
                "guardar" -> {
                    val nome = call.argument<String>("nome")
                    val bytes = call.argument<ByteArray>("bytes")
                    val mime = call.argument<String>("mime") ?: "application/octet-stream"
                    if (nome == null || bytes == null) {
                        result.error("io", "Pedido inválido", null)
                    } else {
                        comPermissao(result) {
                            try {
                                result.success(guardar(nome, bytes, mime))
                            } catch (e: Exception) {
                                result.error("io", e.message ?: e.javaClass.simpleName, null)
                            }
                        }
                    }
                }
                // muitas Android TV só têm um substituto que mostra um aviso em inglês: conta como não ter
                "temEscolha" -> {
                    val pedido = Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType("*/*")
                    val app = pedido.resolveActivity(packageManager)?.packageName
                    result.success(app == null || !app.contains("frameworkpackagestubs"))
                }
                // o espaço livre (bytes) no disco da pasta, para o direto gravado (não precisa de permissão)
                "espacoLivre" -> {
                    val pasta = call.argument<String>("pasta")
                    if (pasta == null) {
                        result.error("io", "Pedido inválido", null)
                    } else {
                        try {
                            result.success(StatFs(pasta).availableBytes)
                        } catch (e: Exception) {
                            result.error("io", e.javaClass.simpleName, null)
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun ecraAtual(): Display? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) display
        else @Suppress("DEPRECATION") (windowManager.defaultDisplay)

    /** Os modos com a resolução atual (só muda a taxa, nunca a resolução). */
    private fun modosMesmaResolucao(ecra: Display): List<Display.Mode> {
        val atual = ecra.mode
        return ecra.supportedModes.filter {
            it.physicalWidth == atual.physicalWidth && it.physicalHeight == atual.physicalHeight
        }
    }

    /** Android 10+ não precisa de permissão; no 9- pede WRITE_EXTERNAL_STORAGE em tempo de execução. */
    private fun comPermissao(result: MethodChannel.Result, acao: () -> Unit) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q ||
            checkSelfPermission(Manifest.permission.WRITE_EXTERNAL_STORAGE) == PackageManager.PERMISSION_GRANTED
        ) {
            acao()
            return
        }
        pedidoPermissao = acao
        falhaPermissao = { result.error("permissao", "Permissão de armazenamento negada", null) }
        requestPermissions(arrayOf(Manifest.permission.WRITE_EXTERNAL_STORAGE), 4711)
    }

    override fun onRequestPermissionsResult(code: Int, perms: Array<out String>, res: IntArray) {
        super.onRequestPermissionsResult(code, perms, res)
        if (code != 4711) return
        val ok = res.isNotEmpty() && res[0] == PackageManager.PERMISSION_GRANTED
        val acao = pedidoPermissao
        val falha = falhaPermissao
        pedidoPermissao = null
        falhaPermissao = null
        if (ok) acao?.invoke() else falha?.invoke()
    }

    private fun listarExistentes(): List<String> {
        val nomes = mutableListOf<String>()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            contentResolver.query(
                MediaStore.Downloads.EXTERNAL_CONTENT_URI,
                arrayOf(MediaStore.MediaColumns.DISPLAY_NAME),
                "${MediaStore.MediaColumns.RELATIVE_PATH} LIKE ?",
                arrayOf("${Environment.DIRECTORY_DOWNLOADS}/%"),
                null
            )?.use { c -> while (c.moveToNext()) nomes.add(c.getString(0)) }
        } else {
            @Suppress("DEPRECATION")
            Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS).list()?.let { nomes.addAll(it) }
        }
        return nomes
    }

    private fun guardar(nome: String, bytes: ByteArray, mime: String): String {
        var nomeReal = nome
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val valores = ContentValues().apply {
                put(MediaStore.MediaColumns.DISPLAY_NAME, nome)
                put(MediaStore.MediaColumns.MIME_TYPE, mime)
                put(MediaStore.MediaColumns.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
                put(MediaStore.MediaColumns.IS_PENDING, 1)
            }
            val uri = contentResolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, valores)
                ?: throw IllegalStateException("O Android recusou criar o ficheiro")
            try {
                (contentResolver.openOutputStream(uri) ?: throw IllegalStateException("Não foi possível abrir o ficheiro"))
                    .use { it.write(bytes) }
                contentResolver.update(uri, ContentValues().apply { put(MediaStore.MediaColumns.IS_PENDING, 0) }, null, null)
                // o MediaStore pode ter renomeado (ficheiro de outra app com o mesmo nome)
                contentResolver.query(uri, arrayOf(MediaStore.MediaColumns.DISPLAY_NAME), null, null, null)?.use { c ->
                    if (c.moveToFirst()) nomeReal = c.getString(0) ?: nome
                }
            } catch (e: Exception) {
                contentResolver.delete(uri, null, null)
                throw e
            }
        } else {
            @Suppress("DEPRECATION")
            val pasta = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS)
            pasta.mkdirs()
            File(pasta, nome).writeBytes(bytes)
        }
        return nomeReal
    }
}
