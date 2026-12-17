// Wallpaper em vídeo (mp4/webm). Fica num arquivo à parte porque precisa do QtMultimedia:
// se o módulo não estiver instalado, só este arquivo falha e o shell segue com a imagem estática.
import QtQuick
import QtMultimedia

Item {
  id: raiz
  property string fonte: ""
  property bool tocando: true
  signal pronto()          // só quando o vídeo realmente começou a tocar
  // o Qt 6 não tem autoplay: toca sempre que a fonte, o estado de carga ou "tocando" mudam
  function tentar() { if (fonte !== "" && tocando && mp.source.toString() !== "") mp.play() }
  MediaPlayer {
    id: mp
    source: raiz.fonte
    videoOutput: vo
    loops: MediaPlayer.Infinite
    onSourceChanged: raiz.tentar()
    onMediaStatusChanged: if (mediaStatus === MediaPlayer.LoadedMedia || mediaStatus === MediaPlayer.BufferedMedia) raiz.tentar()
    onPlaybackStateChanged: if (playbackState === MediaPlayer.PlayingState) raiz.pronto()
    onErrorOccurred: function (erro, msg) { console.log("tx: video: " + msg) }
  }
  VideoOutput { id: vo; anchors.fill: parent; fillMode: VideoOutput.PreserveAspectCrop }
  onTocandoChanged: tocando ? raiz.tentar() : mp.pause()
  onFonteChanged: raiz.tentar()
  Component.onCompleted: raiz.tentar()
}
