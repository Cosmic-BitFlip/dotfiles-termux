// Servidor de notificações (substitui o dunst) + cartões que aparecem sob a barra.
// O notif-mirror continua mandando as do Android por notify-send.
import Quickshell.Services.Notifications
import QtQuick

Item {
  id: raiz
  property string fonte: "JetBrainsMono Nerd Font"
  property bool silencio: false           // não perturbar: sem cartões (o histórico continua)
  property bool mostrar: true             // o shell desliga com o painel aberto
  readonly property var lista: srv.trackedNotifications
  // urgente: crítica ou de um app listado em Configurações > Notificações; nunca expira e fura o não perturbar
  function urgente(n) {
    if (n.urgency === NotificationUrgency.Critical) return true
    var a = String(n.appName).toLowerCase().trim(), l = String(Visual.notif_urg).toLowerCase().split(",")
    for (var i = 0; i < l.length; i++) { var x = l[i].trim(); if (x !== "" && x !== "-" && x === a) return true }
    return false
  }
  readonly property real altura: cartoes.height
  readonly property bool temCartao: cartoes.height > 0

  NotificationServer {
    id: srv
    keepOnReload: true
    bodySupported: true
    actionsSupported: false
    imageSupported: false
    onNotification: n => { n.tracked = true }
  }
  function limpar() { srv.trackedNotifications.values.slice().forEach(function (n) { n.dismiss() }) }

  Column {
    id: cartoes
    width: Visual.notif_larg; spacing: 8
    Repeater {
      model: srv.trackedNotifications
      delegate: Rectangle {
        id: c
        required property var modelData
        required property int index
        property bool novo: true
        // só os N mais recentes (Visual.notif_max), até expirarem
        visible: novo && raiz.mostrar && (!raiz.silencio || raiz.urgente(modelData)) && index >= srv.trackedNotifications.values.length - Visual.notif_max
        width: cartoes.width; height: visible ? col.height + 24 : 0
        radius: Visual.notif_raio; color: Qt.rgba(Tema.mantle.r, Tema.mantle.g, Tema.mantle.b, Visual.notif_opac / 100); border.width: 2
        border.color: raiz.urgente(modelData) ? Tema.love : Tema.overlay
        Timer {
          running: !raiz.urgente(c.modelData)
          interval: c.modelData.expireTimeout > 0 ? c.modelData.expireTimeout * 1000 : Visual.notif_seg * 1000
          onTriggered: c.novo = false
        }
        Column { id: col; x: 14; y: 12; width: parent.width - 28; spacing: 2
          Text { text: c.modelData.appName; font.family: raiz.fonte; font.pixelSize: Visual.fs(13); color: Tema.subtle }
          Text { text: c.modelData.summary; font.family: raiz.fonte; font.pixelSize: Visual.fs(18); font.bold: true; color: Tema.text
            width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight }
          Text { text: c.modelData.body; font.family: raiz.fonte; font.pixelSize: Visual.fs(16); color: Tema.subtle
            width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight; visible: text !== "" }
        }
        MouseArea { anchors.fill: parent; onClicked: c.novo = false }
      }
    }
  }
}
