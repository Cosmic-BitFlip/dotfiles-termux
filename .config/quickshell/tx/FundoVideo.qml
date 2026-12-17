// Wallpaper em vídeo (mp4/webm). Fica num arquivo à parte porque precisa do QtMultimedia:
// se o módulo não estiver instalado, só este arquivo falha e o shell segue com a imagem estática.
import QtQuick
import QtMultimedia

Item {
  id: raiz
  property string fonte: ""
  property bool tocando: true
  signal pronto()
  MediaPlayer {
    id: mp
    source: raiz.fonte
    videoOutput: vo
    loops: MediaPlayer.Infinite
    onMediaStatusChanged: if (mediaStatus === MediaPlayer.LoadedMedia || mediaStatus === MediaPlayer.BufferedMedia) raiz.pronto()
  }
  VideoOutput { id: vo; anchors.fill: parent; fillMode: VideoOutput.PreserveAspectCrop }
  onTocandoChanged: tocando ? mp.play() : mp.pause()
  onFonteChanged: if (fonte !== "" && tocando) mp.play()
  Component.onCompleted: if (fonte !== "" && tocando) mp.play()
}
