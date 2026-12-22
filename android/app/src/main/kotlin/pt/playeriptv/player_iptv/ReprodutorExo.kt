package pt.playeriptv.player_iptv

import android.app.Activity
import android.graphics.Color
import android.graphics.Rect
import android.media.MediaCodecList
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.util.Log
import android.view.Gravity
import android.view.SurfaceView
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.Format
import androidx.media3.common.MediaItem
import androidx.media3.common.MimeTypes
import androidx.media3.common.PlaybackException
import androidx.media3.common.Player
import androidx.media3.common.TrackSelectionOverride
import androidx.media3.common.Tracks
import androidx.media3.common.VideoSize
import androidx.media3.common.text.CueGroup
import androidx.media3.common.util.UnstableApi
import androidx.media3.common.util.Util
import androidx.media3.datasource.DefaultHttpDataSource
import androidx.media3.datasource.HttpDataSource
import androidx.media3.exoplayer.DefaultLoadControl
import androidx.media3.exoplayer.DefaultRenderersFactory
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.exoplayer.analytics.AnalyticsListener
import androidx.media3.exoplayer.hls.DefaultHlsExtractorFactory
import androidx.media3.exoplayer.hls.HlsMediaSource
import androidx.media3.exoplayer.source.MediaSource
import androidx.media3.exoplayer.source.ProgressiveMediaSource
import androidx.media3.exoplayer.trackselection.DefaultTrackSelector
import androidx.media3.exoplayer.video.VideoFrameMetadataListener
import androidx.media3.extractor.DefaultExtractorsFactory
import androidx.media3.extractor.ts.DefaultTsPayloadReaderFactory
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Motor ExoPlayer (Media3) do Android: o vídeo vai do MediaCodec direto para um `SurfaceView` real
 * (plano de vídeo do HWC, libertação de cada imagem alinhada ao vsync, `Surface.setFrameRate`), por
 * baixo da `FlutterView` transparente (ver MainActivity.getTransparencyMode). A interface Flutter
 * deixa a zona do vídeo transparente.
 *
 * Canal `player_iptv/exo` (métodos) e `player_iptv/exo/eventos` (eventos `{id, tipo, …}`).
 * Um só ExoPlayer de cada vez: um `criar` novo liberta o anterior; pedidos com um `id` antigo
 * são ignorados.
 *
 * Segurança: nunca registar nem devolver ao Dart o URL, os cabeçalhos, tokens ou cookies (nem
 * mensagens de exceções, que os podem conter): só códigos.
 */
@OptIn(UnstableApi::class)
class ReprodutorExo(private val activity: Activity, mensageiro: BinaryMessenger) :
    MethodChannel.MethodCallHandler, EventChannel.StreamHandler {

    private val canal = MethodChannel(mensageiro, "player_iptv/exo")
    private val canalEventos = EventChannel(mensageiro, "player_iptv/exo/eventos")
    private var eventos: EventChannel.EventSink? = null
    private val principal = Handler(Looper.getMainLooper())

    private var player: ExoPlayer? = null
    private var idAtual = 0
    // o carregamento (abrir) atual, dado pelo Dart: vai em todos os eventos, para os atrasados do
    // canal anterior (mesmo id, no zapping) serem ignorados
    private var sessaoAtual = 0L
    private var tunel = false

    // Superfícies: um FrameLayout preto por baixo da FlutterView, com o SurfaceView do vídeo dentro.
    private var caixa: FrameLayout? = null
    private var superficie: SurfaceView? = null
    /** Onde fica a caixa (píxeis); null = o ecrã todo. */
    private var lugar: Rect? = null
    private var visivel = false
    private var videoDesligado = false // vídeo desligado por mostrar(false): o MediaCodec é largado

    // Formato da imagem
    private var modoAjuste = "ajustar"
    private var proporcaoPedida: Double? = null
    private var tamanhoVideo: VideoSize = VideoSize.UNKNOWN

    // Estado de um canal aberto
    private var prontoEnviado = false
    private var primeiraImagem = false // a 1.ª imagem deste canal já foi para a Surface
    private var jaTocou = false
    private var aCarregar = false
    private var ultimaPosicao = -1L
    private var descodificadorVideo: String? = null
    private var descodificadorHardware: Boolean? = null
    private var pausadoPeloSistema = false
    private var pausadoEm = 0L
    // a Activity está pausada (entre aoPausar e aoRetomar): um abrir nesse intervalo não toca
    private var emSegundoPlano = false
    // o Dart pediu o ecrã ligado mesmo em pausa (o direto gravado em pausa, até 30 min)
    private var manterEcra = false
    // o canal aberto é o direto gravado (o servidor local em 127.0.0.1): nunca procurável
    private var urlLocal = false

    // O fps medido nas imagens (o TS do Media3 nunca põe Format.frameRate e o HLS das listas não traz
    // FRAME-RATE): sem ele a TV não muda para 50 Hz. Medido na thread do player pelos PTS das imagens
    // a mostrar ([MedidorFps]); a [geracaoFps] muda a cada abrir, e uma medição de outra geração
    // (do canal anterior) não conta.
    @Volatile private var geracaoFps = 0
    private val medidorFps = MedidorFps()
    private var fpsMedido: Double? = null
    // Em túnel o ExoPlayer não chama o ouvinte das imagens: mede-se pelas imagens mostradas
    // (renderedOutputBufferCount) contra a posição, numa janela de alguns segundos.
    private var amostraTunel: Pair<Int, Long>? = null

    /** Na thread do player, antes de cada imagem ir para o ecrã. */
    private val ouvinteImagens = VideoFrameMetadataListener { pts, _, _, _ ->
        val g = geracaoFps
        val fps = medidorFps.registar(g, pts) ?: return@VideoFrameMetadataListener
        principal.post { aoMedirFps(g, fps) }
    }

    init {
        // Os logs do próprio Media3 (ex.: "Playback error" com o stack trace e as causas) podem
        // levar o URL, linhas da playlist e tokens: desligados por completo.
        androidx.media3.common.util.Log.setLogLevel(androidx.media3.common.util.Log.LOG_LEVEL_OFF)
        androidx.media3.common.util.Log.setLogStackTraces(false)
        canal.setMethodCallHandler(this)
        canalEventos.setStreamHandler(this)
    }

    // ---------------------------------------------------------------- canal

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventos = events
    }

    override fun onCancel(arguments: Any?) {
        eventos = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method == "criar") {
            result.success(criar(call.argument<Boolean>("tunel") ?: false))
            return
        }
        val id = (call.argument<Any>("id") as? Number)?.toInt()
        val p = player
        if (id == null || id != idAtual || p == null) {
            // pedido de um player antigo (zapping rápido) ou já descartado: ignora
            result.success(null)
            return
        }
        try {
            when (call.method) {
                "abrir" -> {
                    val url = call.argument<String>("url")
                    if (url.isNullOrEmpty()) {
                        result.error("argumentos", "Falta o endereço", null)
                        return
                    }
                    val cabecalhos = cabecalhosDe(call.argument<Any>("cabecalhos"))
                    if (cabecalhos == null) {
                        result.error("argumentos", "Cabeçalhos inválidos", null) // sem URL nem valores
                        return
                    }
                    abrir(
                        p,
                        url,
                        cabecalhos,
                        (call.argument<Any>("inicioMs") as? Number)?.toLong(),
                        call.argument<String>("mime"),
                        (call.argument<Any>("sessao") as? Number)?.toLong() ?: 0L,
                    )
                    result.success(null)
                }
                "play" -> {
                    pausadoPeloSistema = false
                    if (p.playbackState == Player.STATE_IDLE) p.prepare()
                    p.play()
                    result.success(null)
                }
                "pausar" -> {
                    pausadoPeloSistema = false
                    p.pause()
                    result.success(null)
                }
                "ecraLigado" -> {
                    manterEcra = call.argument<Boolean>("sim") == true
                    atualizarEcraLigado()
                    result.success(null)
                }
                "parar" -> {
                    pausadoPeloSistema = false
                    p.stop()
                    aCarregar = false
                    result.success(null)
                }
                "descartar" -> {
                    libertar(esconder = true)
                    result.success(null)
                }
                "audio" -> {
                    escolherFaixa(p, C.TRACK_TYPE_AUDIO, call.argument<Int>("grupo"), call.argument<Int>("faixa"))
                    result.success(null)
                }
                "legenda" -> {
                    escolherFaixa(
                        p,
                        C.TRACK_TYPE_TEXT,
                        call.argument<Int>("grupo"),
                        call.argument<Int>("faixa"),
                        auto = call.argument<Boolean>("auto") == true,
                    )
                    result.success(null)
                }
                "volume" -> {
                    val v = (call.argument<Any>("v") as? Number)?.toFloat() ?: 1f
                    p.volume = v.coerceIn(0f, 1f)
                    result.success(null)
                }
                "velocidade" -> {
                    val v = (call.argument<Any>("v") as? Number)?.toFloat() ?: 1f
                    p.setPlaybackSpeed(v.coerceIn(0.25f, 4f))
                    result.success(null)
                }
                "ajuste" -> {
                    modoAjuste = call.argument<String>("modo") ?: "ajustar"
                    proporcaoPedida = (call.argument<Any>("proporcao") as? Number)?.toDouble()?.takeIf { it > 0 }
                    aplicarAjuste()
                    result.success(null)
                }
                "caixa" -> {
                    // ao alto o vídeo ocupa só uma parte do ecrã; sem argumentos, ocupa-o todo
                    lugar = call.argument<Int>("largura")?.let { w ->
                        Rect().apply {
                            left = call.argument<Int>("esquerda") ?: 0
                            top = call.argument<Int>("topo") ?: 0
                            right = left + w
                            bottom = top + (call.argument<Int>("altura") ?: 0)
                        }
                    }
                    aplicarLugar()
                    result.success(null)
                }
                "estatisticas" -> result.success(estatisticas(p))
                "janela" -> result.success(janela(p))
                "seekTo" -> {
                    val ms = (call.argument<Any>("ms") as? Number)?.toLong()
                    if (ms == null) {
                        result.error("argumentos", "Falta a posição", null)
                        return
                    }
                    // HLS na janela do direto ou um ficheiro: um progressivo em direto não procura
                    if (p.isCurrentMediaItemSeekable) {
                        val d = p.duration
                        p.seekTo(if (d == C.TIME_UNSET) ms.coerceAtLeast(0L) else ms.coerceIn(0L, d))
                    }
                    result.success(null)
                }
                "mostrar" -> {
                    mostrar(p, call.argument<Boolean>("visivel") ?: false)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        } catch (e: Exception) {
            // sem e.message: pode trazer o endereço
            Log.w(TAG, "${call.method} falhou: ${e.javaClass.simpleName}")
            result.error("exo", "O ExoPlayer recusou o pedido (${e.javaClass.simpleName})", null)
        }
    }

    // ---------------------------------------------------------------- player

    private fun criar(comTunel: Boolean): Int {
        libertar()
        lugar = null
        aplicarLugar()
        tunel = comTunel
        val renderizadores = DefaultRenderersFactory(activity)
            .setEnableDecoderFallback(true)
            .setExtensionRendererMode(DefaultRenderersFactory.EXTENSION_RENDERER_MODE_OFF)
        val seletor = DefaultTrackSelector(activity)
        seletor.setParameters(seletor.buildUponParameters().setTunnelingEnabled(comTunel))
        // Direto: começa depressa (1,5 s) e retoma com 2,5 s; guarda até 60 s à frente. Cada ligação
        // nova de muitos servidores traz logo 20–50 s (a rajada) e fecha ao fim de poucos segundos:
        // com o máximo a 30 s, o resto ficava no socket e perdia-se. Abaixo do mínimo (30 s) lê-se
        // sempre, mesmo com o limite de bytes (o tempo primeiro); acima, até aos 60 s ou aos 64 MiB
        // (60 s cabem até ~8,9 Mb/s; num canal pesado o heap Java não passa dos 64 MiB, em vez dos
        // ~144 MB por omissão do Media3).
        val carga = DefaultLoadControl.Builder()
            .setBufferDurationsMs(30_000, 60_000, 1_500, 2_500)
            .setTargetBufferBytes(64 shl 20)
            .setPrioritizeTimeOverSizeThresholds(true)
            .build()
        val p = ExoPlayer.Builder(activity, renderizadores)
            .setTrackSelector(seletor)
            .setLoadControl(carga)
            .setLooper(Looper.getMainLooper())
            .build()
        // nenhuma taxa pedida à Surface: o modo de ecrã (50/60 Hz) é só da app (canal player_iptv/ecra,
        // que o deixa de um player para o seguinte). O pedido do ExoPlayer chegava depois de ~1 s de
        // imagem (o fps medido) e só valia com o player aberto: em várias TVs mudava o modo por cima do
        // canal (preto e sem som 2–3 s) no 1.º canal de cada lista
        p.setVideoChangeFrameRateStrategy(C.VIDEO_CHANGE_FRAME_RATE_STRATEGY_OFF)
        p.addListener(ouvinte)
        p.addAnalyticsListener(analise)
        p.setVideoFrameMetadataListener(ouvinteImagens)
        idAtual += 1
        sessaoAtual = 0L
        player = p
        // o vídeo escondido (mostrar(false) ou ainda nunca mostrado) começa com a faixa de vídeo
        // desligada: sem MediaCodec até ao mostrar(true)
        videoDesligado = !visivel
        if (videoDesligado) {
            p.trackSelectionParameters = p.trackSelectionParameters.buildUpon()
                .setTrackTypeDisabled(C.TRACK_TYPE_VIDEO, true).build()
        }
        prepararSuperficie()
        superficie?.let { p.setVideoSurfaceHolder(it.holder) }
        principal.removeCallbacks(relogio)
        principal.postDelayed(relogio, INTERVALO_POSICAO_MS)
        Log.i(TAG, "criar: id=$idAtual tunel=$comTunel")
        return idAtual
    }

    private fun abrir(
        p: ExoPlayer,
        url: String,
        cabecalhos: Map<String, String>,
        inicioMs: Long?,
        mime: String?,
        sessao: Long,
    ) {
        // antes de tudo: os eventos que este abrir já emite (aCarregar) são desta sessão
        sessaoAtual = sessao
        prontoEnviado = false
        primeiraImagem = false
        jaTocou = false
        ultimaPosicao = -1L
        tamanhoVideo = VideoSize.UNKNOWN
        pausadoPeloSistema = false
        recomecarFps()
        // zapping: o mesmo player (mesmo id) abre o canal seguinte; as faixas escolhidas no canal
        // anterior não se aplicam a este (a legenda desligada e o vídeo escondido mantêm-se)
        p.trackSelectionParameters = p.trackSelectionParameters.buildUpon()
            .clearOverridesOfType(C.TRACK_TYPE_AUDIO)
            .clearOverridesOfType(C.TRACK_TYPE_TEXT)
            .build()
        val agente = cabecalhos.entries.firstOrNull { it.key.equals("User-Agent", ignoreCase = true) }?.value
        val resto = cabecalhos.filterKeys { !it.equals("User-Agent", ignoreCase = true) }
        val http = DefaultHttpDataSource.Factory()
            .setConnectTimeoutMs(10_000)
            .setReadTimeoutMs(15_000)
            .setAllowCrossProtocolRedirects(true)
            .setDefaultRequestProperties(resto)
        if (!agente.isNullOrEmpty()) http.setUserAgent(agente)

        val uri = Uri.parse(url)
        urlLocal = uri.host == "127.0.0.1"
        val hls = eHls(url, uri, mime)
        // TS em direto: aceitar imagens-chave sem IDR (muitos canais IPTV) e detetar as unidades de
        // acesso (H.264 sem AUD), para começar no 1.º I-frame em vez de esperar por um IDR
        val flagsTs = DefaultTsPayloadReaderFactory.FLAG_ALLOW_NON_IDR_KEYFRAMES or
            DefaultTsPayloadReaderFactory.FLAG_DETECT_ACCESS_UNITS
        val fonte: MediaSource = if (hls) {
            HlsMediaSource.Factory(http)
                .setExtractorFactory(DefaultHlsExtractorFactory(flagsTs, true))
                .setAllowChunklessPreparation(true)
                .createMediaSource(MediaItem.Builder().setUri(uri).setMimeType(MimeTypes.APPLICATION_M3U8).build())
        } else {
            val extratores = DefaultExtractorsFactory().setTsExtractorFlags(flagsTs)
            ProgressiveMediaSource.Factory(http, extratores)
                .createMediaSource(MediaItem.fromUri(uri))
        }
        Log.i(TAG, "abrir: id=$idAtual ${if (hls) "hls" else "progressivo"}") // nunca o URL
        if (inicioMs != null && inicioMs > 0) p.setMediaSource(fonte, inicioMs) else p.setMediaSource(fonte)
        p.prepare()
        if (emSegundoPlano) {
            // a app está escondida: prepara mas não toca; o aoRetomar põe-no a tocar ao voltar
            p.playWhenReady = false
            pausadoPeloSistema = true
            pausadoEm = SystemClock.elapsedRealtime()
        } else {
            p.playWhenReady = true
        }
        definirACarregar(true)
    }

    /** Os cabeçalhos têm de ser um mapa de texto para texto; `null` se vierem noutro formato. */
    private fun cabecalhosDe(valor: Any?): Map<String, String>? {
        if (valor == null) return emptyMap()
        if (valor !is Map<*, *>) return null
        val mapa = LinkedHashMap<String, String>()
        for ((k, v) in valor) {
            if (k !is String || v !is String) return null
            mapa[k] = v
        }
        return mapa
    }

    private fun eHls(url: String, uri: Uri, mime: String?): Boolean {
        if (mime != null && (mime.contains("mpegurl", ignoreCase = true) || mime.contains("m3u8", ignoreCase = true))) return true
        if (Util.inferContentType(uri) == C.CONTENT_TYPE_HLS) return true
        // Xtream e afins: ".../canal.m3u8?token=…", "…&output=m3u8", "…?extension=m3u8"
        return url.lowercase().contains("m3u8")
    }

    /** Liberta o ExoPlayer. [esconder]: também esconde o vídeo (descartar); um `criar` mantém-no. */
    private fun libertar(esconder: Boolean = false) {
        principal.removeCallbacks(relogio)
        if (esconder) {
            visivel = false
            superficie?.visibility = View.GONE
            lugar = null
            aplicarLugar()
        }
        val p = player ?: return
        player = null
        manterEcra = false
        urlLocal = false
        atualizarEcraLigado()
        p.removeListener(ouvinte)
        p.removeAnalyticsListener(analise)
        p.clearVideoFrameMetadataListener(ouvinteImagens)
        recomecarFps()
        p.clearVideoSurface()
        p.release()
        aCarregar = false
        descodificadorVideo = null
        descodificadorHardware = null
        videoDesligado = false
        pausadoPeloSistema = false
        Log.i(TAG, "libertar: id=$idAtual")
    }

    /** Sem grupo: o áudio (e a legenda com `auto`) volta à escolha automática do ExoPlayer; a
     *  legenda sem `auto` desliga-se. */
    private fun escolherFaixa(p: ExoPlayer, tipo: Int, grupo: Int?, faixa: Int?, auto: Boolean = false) {
        val construtor = p.trackSelectionParameters.buildUpon()
        if (grupo == null || faixa == null) {
            construtor.clearOverridesOfType(tipo)
            when {
                tipo == C.TRACK_TYPE_AUDIO -> Unit
                auto -> construtor.setTrackTypeDisabled(tipo, false)
                else -> construtor.setTrackTypeDisabled(tipo, true)
            }
            p.trackSelectionParameters = construtor.build()
            return
        }
        val grupos = p.currentTracks.groups
        if (grupo !in grupos.indices) return
        val g = grupos[grupo]
        if (g.type != tipo || faixa !in 0 until g.length) return
        p.trackSelectionParameters = construtor
            .setTrackTypeDisabled(tipo, false)
            .setOverrideForType(TrackSelectionOverride(g.mediaTrackGroup, faixa))
            .build()
    }

    private fun estatisticas(p: ExoPlayer): Map<String, Any?> {
        val contadores = p.videoDecoderCounters
        contadores?.ensureUpdated()
        val v = p.videoFormat
        val a = p.audioFormat
        // o do formato (MP4, HLS com FRAME-RATE) ou o medido nas imagens (TS, HLS sem FRAME-RATE)
        val fps = v?.frameRate?.takeIf { it != Format.NO_VALUE.toFloat() && it > 0 }?.toDouble() ?: fpsMedido
        val largura = v?.width?.takeIf { it > 0 }
        val altura = v?.height?.takeIf { it > 0 }
        val bitrate = v?.let { f ->
            listOf(f.averageBitrate, f.peakBitrate, f.bitrate).firstOrNull { it > 0 }
        }
        return mapOf(
            "perdidas" to (contadores?.droppedBufferCount ?: 0),
            "renderizadas" to (contadores?.renderedOutputBufferCount ?: 0),
            "saltadas" to (contadores?.skippedOutputBufferCount ?: 0),
            "perdidasSeguidasMax" to (contadores?.maxConsecutiveDroppedBufferCount ?: 0),
            "fps" to fps,
            "fpsMedido" to fpsMedido,
            "codec" to (v?.codecs ?: v?.sampleMimeType),
            "mime" to v?.sampleMimeType,
            "descodificador" to descodificadorVideo,
            "hardware" to descodificadorHardware,
            "largura" to largura,
            "altura" to altura,
            "resolucao" to if (largura != null && altura != null) "${largura}x$altura" else null,
            "bitrate" to bitrate,
            "audioCodec" to (a?.codecs ?: a?.sampleMimeType),
            "bufferMs" to p.totalBufferedDuration,
            "tunel" to tunel,
            // pedido não quer dizer ativo: o seletor só o liga se o áudio e o vídeo o permitirem
            "tunelAtivo" to p.isTunnelingEnabled,
            "visivel" to visivel,
        )
    }

    // ---------------------------------------------------------------- eventos

    /** A posição e o comprimento da janela (no HLS em direto, a janela; num ficheiro, ele todo). */
    private fun janela(p: ExoPlayer): Map<String, Any?> {
        val d = p.duration
        return mapOf(
            "posicaoMs" to p.currentPosition,
            "duracaoMs" to if (d == C.TIME_UNSET) null else d,
            "bufferAteMs" to p.bufferedPosition,
            "procuravel" to p.isCurrentMediaItemSeekable,
            "direto" to eDireto(),
        )
    }

    /** Um direto (sem fim conhecido): HLS em direto ou um progressivo que não se pode procurar. */
    private fun eDireto(): Boolean {
        val p = player ?: return true
        return p.isCurrentMediaItemLive || !p.isCurrentMediaItemSeekable
    }

    /** Canal novo (ou player largado): a medição do fps recomeça. */
    private fun recomecarFps() {
        geracaoFps += 1
        fpsMedido = null
        amostraTunel = null
    }

    /** Uma medição nova da thread do player: só a da geração atual vai para o Dart. */
    private fun aoMedirFps(geracao: Int, fps: Double) {
        if (geracao != geracaoFps || player == null) return
        if (fpsMedido?.let { Math.abs(it - fps) < 0.01 } == true) return
        fpsMedido = fps
        Log.i(TAG, "fps medido: id=$idAtual ${"%.3f".format(fps)}")
        enviar("fps", mapOf("valor" to fps))
    }

    /**
     * Em túnel não há ouvinte das imagens: imagens mostradas / tempo do vídeo, numa janela de
     * [JANELA_TUNEL_MS] de vídeo a tocar, arredondado ao fps comum mais perto ([MedidorFps.arredondar]).
     */
    private fun medirFpsEmTunel(p: ExoPlayer) {
        if (fpsMedido != null || !p.isPlaying || !primeiraImagem) return
        val c = p.videoDecoderCounters ?: return
        c.ensureUpdated()
        val agora = c.renderedOutputBufferCount to p.currentPosition
        val inicio = amostraTunel
        if (inicio == null || agora.second < inicio.second || agora.first < inicio.first) {
            amostraTunel = agora
            return
        }
        val ms = agora.second - inicio.second
        if (ms < JANELA_TUNEL_MS) return
        val fps = MedidorFps.arredondar((agora.first - inicio.first) * 1000.0 / ms)
        if (fps == null) {
            amostraTunel = agora // uma janela estranha (paragem, salto): tenta-se outra
            return
        }
        aoMedirFps(geracaoFps, fps)
    }

    private fun enviar(tipo: String, dados: Map<String, Any?> = emptyMap()) {
        val sink = eventos ?: return
        sink.success(HashMap<String, Any?>(dados).apply {
            put("id", idAtual)
            put("sessao", sessaoAtual)
            put("tipo", tipo)
        })
    }

    private fun definirACarregar(valor: Boolean) {
        if (aCarregar == valor) return
        aCarregar = valor
        enviar("aCarregar", mapOf("valor" to valor, "percentagem" to if (valor) percentagemCarga() else 100.0))
    }

    /** Quanto do buffer pedido para começar (1,5 s) ou retomar (2,5 s) já chegou, em %. */
    private fun percentagemCarga(): Double {
        val p = player ?: return 0.0
        val alvo = if (jaTocou) 2_500.0 else 1_500.0
        return (p.totalBufferedDuration / alvo * 100.0).coerceIn(0.0, 100.0)
    }

    /** Posição (≤ 2/s) e, enquanto carrega, a percentagem do buffer. */
    private val relogio = object : Runnable {
        override fun run() {
            val p = player ?: return
            if (aCarregar) {
                enviar("aCarregar", mapOf("valor" to true, "percentagem" to percentagemCarga()))
            }
            medirFpsEmTunel(p)
            if (p.isPlaying) {
                val ms = p.currentPosition
                if (ms != ultimaPosicao) {
                    ultimaPosicao = ms
                    enviar("posicao", mapOf("ms" to ms))
                }
            }
            principal.postDelayed(this, INTERVALO_POSICAO_MS)
        }
    }

    private val ouvinte = object : Player.Listener {
        override fun onPlaybackStateChanged(estado: Int) {
            when (estado) {
                Player.STATE_BUFFERING -> definirACarregar(true)
                Player.STATE_READY -> {
                    definirACarregar(false)
                    jaTocou = true
                    if (!prontoEnviado) {
                        prontoEnviado = true
                        enviar("pronto", mapOf("direto" to eDireto()))
                    }
                }
                Player.STATE_ENDED -> {
                    definirACarregar(false)
                    // num direto é um corte do servidor: o Dart reabre o canal (como no mpv)
                    enviar("fim", mapOf("direto" to eDireto()))
                }
                Player.STATE_IDLE -> definirACarregar(false)
            }
            atualizarEcraLigado()
        }

        override fun onPlayWhenReadyChanged(tocar: Boolean, razao: Int) {
            atualizarEcraLigado()
        }

        override fun onPlayerError(erro: PlaybackException) {
            val p = player ?: return
            // direto HLS que ficou para trás da janela: volta à ponta, sem incomodar o Dart
            if (erro.errorCode == PlaybackException.ERROR_CODE_BEHIND_LIVE_WINDOW) {
                Log.i(TAG, "atrás da janela do direto: volta à ponta")
                p.seekToDefaultPosition()
                p.prepare()
                return
            }
            definirACarregar(false)
            // o canal falhou: o aoRetomar já não o volta a tocar (por baixo do cartão de erro); quem
            // decide agora é o Dart (reabrir ou mostrar o erro)
            pausadoPeloSistema = false
            // a falhar a descodificar ou no AudioTrack antes de o canal começar (sem `pronto` ou, com
            // vídeo, sem a 1.ª imagem): é o aparelho que não toca este formato; depois disso é
            // passageiro (rede, dados estragados)
            val temVideo = !videoDesligado && p.currentTracks.isTypeSelected(C.TRACK_TYPE_VIDEO)
            val antesDeComecar = !prontoEnviado || (temVideo && !primeiraImagem)
            val formato = erro.errorCode in CODIGOS_FORMATO ||
                (antesDeComecar && (erro.errorCode == PlaybackException.ERROR_CODE_DECODING_FAILED ||
                    erro.errorCode in CODIGOS_AUDIO_TRACK))
            // só o nome do código (e o código HTTP): a mensagem e a causa podem trazer o endereço
            val http = (erro.cause as? HttpDataSource.InvalidResponseCodeException)?.responseCode
            val mensagem = when {
                formato -> "Formato ou descodificador não suportado neste aparelho"
                http != null -> "O servidor respondeu com o código HTTP $http"
                erro.errorCode in 2000..2999 -> "Falha de rede ao abrir o canal"
                else -> "O ExoPlayer não conseguiu tocar o canal"
            }
            Log.w(TAG, "erro: id=$idAtual ${erro.errorCodeName}${if (http != null) " HTTP $http" else ""} causa=${erro.cause?.javaClass?.simpleName}")
            enviar(
                "erro",
                mapOf(
                    "codigo" to erro.errorCodeName,
                    "numero" to erro.errorCode,
                    "mensagem" to mensagem,
                    "formato" to formato,
                    // rede (IO, HTTP): com o canal aberto, o Dart trata-a como um corte e reabre
                    "rede" to (!formato && erro.errorCode in 2000..2999),
                ),
            )
        }

        override fun onRenderedFirstFrame() {
            // uma vez por canal (também volta a vir depois de ligar o vídeo de novo ou de um seek)
            if (primeiraImagem) return
            primeiraImagem = true
            // o Dart tira o "A abrir…" já, sem esperar pela posição (que vai a cada 500 ms)
            enviar("primeiraImagem")
        }

        override fun onVideoSizeChanged(tamanho: VideoSize) {
            if (tamanho.width <= 0 || tamanho.height <= 0) return
            tamanhoVideo = tamanho
            aplicarAjuste()
            enviar(
                "tamanho",
                mapOf(
                    "largura" to tamanho.width,
                    "altura" to tamanho.height,
                    "proporcaoPixel" to tamanho.pixelWidthHeightRatio.toDouble(),
                ),
            )
        }

        override fun onTracksChanged(faixas: Tracks) {
            val p = player ?: return
            if (faixas.isEmpty) return
            // áudio ou vídeo que o aparelho não descodifica: o Dart passa ao mpv
            for ((tipo, nome) in listOf(C.TRACK_TYPE_VIDEO to "video", C.TRACK_TYPE_AUDIO to "audio")) {
                if (faixas.containsType(tipo) && !faixas.isTypeSupported(tipo, true)) {
                    Log.w(TAG, "sem descodificador de $nome: id=$idAtual")
                    p.stop()
                    definirACarregar(false)
                    enviar(
                        "erro",
                        mapOf(
                            "codigo" to "SEM_DESCODIFICADOR_${nome.uppercase()}",
                            "numero" to 0,
                            "mensagem" to "O aparelho não descodifica o ${if (nome == "video") "vídeo" else "áudio"} deste canal",
                            "formato" to true,
                        ),
                    )
                    return
                }
            }
            val audio = mutableListOf<Map<String, Any?>>()
            val legendas = mutableListOf<Map<String, Any?>>()
            var audioAtual: Map<String, Int>? = null
            var legendaAtual: Map<String, Int>? = null
            faixas.groups.forEachIndexed { gi, g ->
                val lista = when (g.type) {
                    C.TRACK_TYPE_AUDIO -> audio
                    C.TRACK_TYPE_TEXT -> legendas
                    else -> return@forEachIndexed
                }
                for (fi in 0 until g.length) {
                    val f = g.getTrackFormat(fi)
                    lista.add(
                        mapOf(
                            "grupo" to gi,
                            "faixa" to fi,
                            "lingua" to f.language,
                            "rotulo" to (f.label ?: rotuloDe(f)),
                            "suportada" to g.isTrackSupported(fi),
                        ),
                    )
                    if (g.isTrackSelected(fi)) {
                        val sel = mapOf("grupo" to gi, "faixa" to fi)
                        if (g.type == C.TRACK_TYPE_AUDIO) audioAtual = sel else legendaAtual = sel
                    }
                }
            }
            enviar("faixas", mapOf("audio" to audio, "legendas" to legendas))
            enviar("faixaAtual", mapOf("audio" to audioAtual, "legenda" to legendaAtual))
        }

        override fun onCues(cues: CueGroup) {
            // sem media3-ui: o texto da legenda vai para o Dart desenhar
            val texto = cues.cues.mapNotNull { it.text?.toString() }.joinToString("\n")
            enviar("legendaTexto", mapOf("texto" to texto))
        }
    }

    /**
     * O descodificador é de hardware? No Android 10+ pergunta-se ao sistema; antes, pelo nome (os de
     * software são os da Google/AOSP: `OMX.google.*`, `c2.android.*`, e os `*.sw.*`). Com o
     * `setEnableDecoderFallback` o ExoPlayer pode passar ao software sem avisar: as estatísticas dizem-no.
     */
    private fun eHardware(nome: String): Boolean = hardwarePorNome.getOrPut(nome) { perguntarHardware(nome) }

    /** O resultado de [eHardware] por nome: a lista de descodificadores não se cria em cada zapping. */
    private val hardwarePorNome = HashMap<String, Boolean>()

    private fun perguntarHardware(nome: String): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            try {
                MediaCodecList(MediaCodecList.ALL_CODECS).codecInfos.firstOrNull { it.name == nome }?.let {
                    return it.isHardwareAccelerated
                }
            } catch (e: Exception) {
                Log.w(TAG, "lista de descodificadores: ${e.javaClass.simpleName}")
            }
        }
        val n = nome.lowercase()
        return !(n.startsWith("omx.google.") || n.startsWith("c2.android.") || n.startsWith("omx.ffmpeg.") ||
            n.contains(".sw."))
    }

    private fun rotuloDe(f: Format): String? {
        val partes = mutableListOf<String>()
        f.sampleMimeType?.let { partes.add(it.substringAfter('/')) }
        if (f.channelCount > 0) partes.add("${f.channelCount} canais")
        return partes.joinToString(" · ").ifEmpty { null }
    }

    private val analise = object : AnalyticsListener {
        override fun onVideoDecoderInitialized(
            eventTime: AnalyticsListener.EventTime,
            decoderName: String,
            initializedTimestampMs: Long,
            initializationDurationMs: Long,
        ) {
            descodificadorVideo = decoderName
            descodificadorHardware = eHardware(decoderName)
            Log.i(TAG, "descodificador de vídeo: $decoderName hardware=$descodificadorHardware (${initializationDurationMs} ms)")
        }
    }

    // ---------------------------------------------------------------- superfícies

    /**
     * Põe (uma vez) a caixa preta com o `SurfaceView` no FrameLayout do conteúdo, no índice 0, por
     * baixo da FlutterView. O `SurfaceView` do vídeo fica com a ordem em Z normal (por trás da janela,
     * que lhe abre um "buraco"); o `FlutterSurfaceView` transparente tem `setZOrderOnTop(true)` (fica
     * por cima da janela). Ordem: vídeo < janela (caixa preta com o buraco) < Flutter.
     */
    private fun prepararSuperficie() {
        if (caixa != null) return
        val conteudo = activity.findViewById<ViewGroup>(android.R.id.content) ?: return
        val sv = SurfaceView(activity).apply {
            visibility = if (visivel) View.VISIBLE else View.GONE
            // nunca tapar a interface: nada de setZOrderOnTop / setZOrderMediaOverlay aqui
        }
        val c = FrameLayout(activity).apply {
            setBackgroundColor(Color.BLACK)
            isFocusable = false
            importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO_HIDE_DESCENDANTS
            addView(sv, FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT, Gravity.CENTER,
            ))
            addOnLayoutChangeListener { _, l, t, r, b, ol, ot, or_, ob ->
                if (r - l != or_ - ol || b - t != ob - ot) principal.post { aplicarAjuste() }
            }
        }
        conteudo.addView(c, 0, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
        caixa = c
        superficie = sv
        aplicarLugar()
    }

    /** Põe a caixa preta (e o vídeo dentro dela) em [lugar]; o ajuste refaz-se com o tamanho novo. */
    private fun aplicarLugar() {
        val c = caixa ?: return
        val lp = c.layoutParams as? FrameLayout.LayoutParams ?: return
        val r = lugar
        lp.gravity = Gravity.TOP or Gravity.START
        lp.width = r?.width() ?: ViewGroup.LayoutParams.MATCH_PARENT
        lp.height = r?.height() ?: ViewGroup.LayoutParams.MATCH_PARENT
        lp.leftMargin = r?.left ?: 0
        lp.topMargin = r?.top ?: 0
        c.layoutParams = lp
    }

    private fun mostrar(p: ExoPlayer, sim: Boolean) {
        prepararSuperficie()
        visivel = sim
        superficie?.visibility = if (sim) View.VISIBLE else View.GONE
        atualizarEcraLigado()
        // escondido: desliga o vídeo para o MediaCodec ser largado (sem Surface o ExoPlayer
        // continuaria a descodificar para uma Surface de reserva); volta ao mostrar
        if (!sim && !videoDesligado) {
            videoDesligado = true
            p.trackSelectionParameters = p.trackSelectionParameters.buildUpon()
                .setTrackTypeDisabled(C.TRACK_TYPE_VIDEO, true).build()
        } else if (sim && videoDesligado) {
            videoDesligado = false
            p.trackSelectionParameters = p.trackSelectionParameters.buildUpon()
                .setTrackTypeDisabled(C.TRACK_TYPE_VIDEO, false).build()
        }
        if (sim) aplicarAjuste()
    }

    /**
     * O ecrã fica ligado (sem proteção de ecrã nem suspensão do Fire TV) enquanto o vídeo está à
     * vista e a tocar (ou à espera de dados para continuar), ou quando o Dart o pede em pausa
     * ([manterEcra]: o direto gravado em pausa, que se apagava se a proteção de ecrã pusesse a app em
     * segundo plano); em pausa, escondido, parado, no fim ou largado volta a poder apagar. Com o mpv
     * era o `Video` do media_kit que pedia o wakelock.
     */
    private fun atualizarEcraLigado() {
        val sv = superficie ?: return
        val p = player
        val aTocar = p != null && p.playWhenReady &&
            (p.playbackState == Player.STATE_READY || p.playbackState == Player.STATE_BUFFERING)
        val ligado = visivel && p != null && (aTocar || manterEcra)
        if (sv.keepScreenOn != ligado) sv.keepScreenOn = ligado
    }

    /** Tamanho do `SurfaceView` dentro da caixa: ajustar (barras), preencher (corta) ou esticar. */
    private fun aplicarAjuste() {
        val c = caixa ?: return
        val sv = superficie ?: return
        val cw = c.width
        val ch = c.height
        if (cw <= 0 || ch <= 0) return
        val v = tamanhoVideo
        val proporcao = proporcaoPedida
            ?: if (v.width > 0 && v.height > 0) v.width * v.pixelWidthHeightRatio.toDouble() / v.height else null
        var w = ViewGroup.LayoutParams.MATCH_PARENT
        var h = ViewGroup.LayoutParams.MATCH_PARENT
        if (proporcao != null && modoAjuste != "esticar") {
            val ecra = cw.toDouble() / ch
            val pelaAltura = if (modoAjuste == "preencher") ecra < proporcao else ecra > proporcao
            if (pelaAltura) {
                h = ch
                w = Math.round(ch * proporcao).toInt()
            } else {
                w = cw
                h = Math.round(cw / proporcao).toInt()
            }
        }
        val lp = sv.layoutParams as FrameLayout.LayoutParams
        if (lp.width != w || lp.height != h) {
            lp.width = w
            lp.height = h
            lp.gravity = Gravity.CENTER
            sv.layoutParams = lp
        }
    }

    // ---------------------------------------------------------------- ciclo de vida da Activity

    /** onPause/onStop: pausa (a Surface é largada pelo próprio SurfaceView ao esconder a janela). */
    fun aoPausar() {
        emSegundoPlano = true
        val p = player ?: return
        if (p.playWhenReady) {
            pausadoPeloSistema = true
            pausadoEm = SystemClock.elapsedRealtime()
            p.pause()
        }
    }

    /**
     * onResume: retoma o que o sistema pausou. Num direto parado há mais de 10 s volta à ponta
     * (o buffer guardado já está velho); a primeira imagem nova vai para a Surface recriada. O
     * direto gravado (URL local) não: não é procurável (o seek recomeçava o pedido no `desde` com
     * que abriu) e quem decide é o Dart (fecha a sessão em segundo plano e reabre no direto).
     */
    fun aoRetomar() {
        emSegundoPlano = false
        val p = player ?: return
        if (!pausadoPeloSistema) return
        pausadoPeloSistema = false
        val direto = p.isCurrentMediaItemLive || !p.isCurrentMediaItemSeekable
        if (direto && !urlLocal && SystemClock.elapsedRealtime() - pausadoEm > 10_000) {
            p.seekToDefaultPosition()
            if (p.playbackState == Player.STATE_IDLE) p.prepare()
        }
        p.play()
    }

    /** onDestroy: liberta tudo. */
    fun destruir() {
        libertar(esconder = true)
        canal.setMethodCallHandler(null)
        canalEventos.setStreamHandler(null)
        eventos = null
        caixa?.let { (it.parent as? ViewGroup)?.removeView(it) }
        caixa = null
        superficie = null
    }

    companion object {
        private const val TAG = "ReprodutorExo"
        private const val INTERVALO_POSICAO_MS = 500L
        private const val JANELA_TUNEL_MS = 4_000L

        /**
         * Erros de descodificador/formato: o Dart pode passar ao mpv. O resto (rede, HTTP…) não, exceto
         * DECODING_FAILED e os do AudioTrack antes de o canal começar (ver onPlayerError).
         */
        private val CODIGOS_FORMATO = setOf(
            PlaybackException.ERROR_CODE_DECODER_INIT_FAILED,
            PlaybackException.ERROR_CODE_DECODER_QUERY_FAILED,
            PlaybackException.ERROR_CODE_DECODING_FORMAT_EXCEEDS_CAPABILITIES,
            PlaybackException.ERROR_CODE_DECODING_FORMAT_UNSUPPORTED,
            PlaybackException.ERROR_CODE_PARSING_CONTAINER_MALFORMED,
            PlaybackException.ERROR_CODE_PARSING_MANIFEST_MALFORMED,
            PlaybackException.ERROR_CODE_PARSING_CONTAINER_UNSUPPORTED,
            PlaybackException.ERROR_CODE_PARSING_MANIFEST_UNSUPPORTED,
        )

        /** Erros do AudioTrack (5000–5999: abrir, escrever, offload): formato só antes de o canal começar. */
        private val CODIGOS_AUDIO_TRACK = 5000..5999
    }
}

/**
 * Mede as imagens por segundo de um vídeo pelos PTS das imagens a mostrar: a mediana dos intervalos
 * das últimas [AMOSTRAS] (uma imagem perdida ou um intervalo estranho não mexem na mediana). Usado só
 * na thread do player; uma [registar] com outra geração (canal novo) recomeça do zero.
 */
internal class MedidorFps {
    private var geracao = Int.MIN_VALUE
    private val pts = LongArray(AMOSTRAS + 1)
    private var n = 0
    private var ultimo = Long.MIN_VALUE
    private var enviado: Double? = null

    /** Regista o PTS (µs) de uma imagem; devolve o fps quando há amostras e ele mudou, senão null. */
    fun registar(g: Int, ptsUs: Long): Double? {
        if (g != geracao) {
            geracao = g
            n = 0
            ultimo = Long.MIN_VALUE
            enviado = null
        }
        // para trás ou um buraco grande (salto, descontinuidade): recomeça a janela
        if (ultimo != Long.MIN_VALUE && (ptsUs <= ultimo || ptsUs - ultimo > 1_000_000L)) n = 0
        ultimo = ptsUs
        if (n == pts.size) {
            System.arraycopy(pts, 1, pts, 0, pts.size - 1)
            n--
        }
        pts[n++] = ptsUs
        if (n < pts.size) return null
        val deltas = LongArray(AMOSTRAS) { pts[it + 1] - pts[it] }
        deltas.sort()
        val mediana = (deltas[AMOSTRAS / 2 - 1] + deltas[AMOSTRAS / 2]) / 2.0
        if (mediana <= 0) return null
        val fps = Math.round(1e6 / mediana * 1000.0) / 1000.0
        val antes = enviado
        // só se manda outra vez se mudou de verdade (mais de 2%)
        if (antes != null && Math.abs(antes - fps) / antes < 0.02) return null
        enviado = fps
        return fps
    }

    companion object {
        /** ~30 imagens: pouco mais de 1 s a 25 fps. */
        const val AMOSTRAS = 30
        private val COMUNS = doubleArrayOf(23.976, 24.0, 25.0, 29.97, 30.0, 50.0, 59.94, 60.0)

        /** O fps comum mais perto de [fps] (até 3% de diferença), ou null. */
        fun arredondar(fps: Double): Double? {
            val melhor = COMUNS.minByOrNull { Math.abs(it - fps) } ?: return null
            return if (Math.abs(melhor - fps) / melhor <= 0.03) melhor else null
        }
    }
}
