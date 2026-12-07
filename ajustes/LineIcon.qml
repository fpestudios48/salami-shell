// LineIcon.qml — iconos de trazo (estilo lineal) para el lanzador.
// Sin materiales de terceros: cada icono se dibuja con Canvas sobre una rejilla
// de 24x24, solo trazos, color de acento y sin relleno.
import QtQuick

Item {
    id: raiz
    property string tipo: "generic"
    property color color: "#7fe6c0"
    property real grosor: 2

    Canvas {
        id: lienzo
        anchors.fill: parent
        onPaint: {
            var ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            var s = Math.min(width, height) / 24.0;
            ctx.save();
            ctx.translate((width - 24 * s) / 2, (height - 24 * s) / 2);
            ctx.strokeStyle = raiz.color;
            ctx.lineWidth = raiz.grosor * s;
            ctx.lineCap = "round";
            ctx.lineJoin = "round";
            function L(x1, y1, x2, y2) {
                ctx.beginPath(); ctx.moveTo(x1 * s, y1 * s); ctx.lineTo(x2 * s, y2 * s); ctx.stroke();
            }
            function R(x, y, w, h) {
                ctx.beginPath();
                ctx.rect(x * s, y * s, w * s, h * s);
                ctx.stroke();
            }
            function C(cx, cy, r) {
                ctx.beginPath(); ctx.arc(cx * s, cy * s, r * s, 0, Math.PI * 2); ctx.stroke();
            }
            var t = raiz.tipo;
            if (t === "gear") {
                C(12, 12, 4.2);
                for (var i = 0; i < 8; i++) {
                    var a = i * Math.PI / 4;
                    L(12 + Math.cos(a) * 6.2, 12 + Math.sin(a) * 6.2,
                      12 + Math.cos(a) * 9.0, 12 + Math.sin(a) * 9.0);
                }
            } else if (t === "camera") {
                R(2.5, 7, 19, 13);
                L(7, 7, 9, 4); L(9, 4, 15, 4); L(15, 4, 17, 7);
                C(12, 13.5, 3.8);
            } else if (t === "terminal") {
                R(2.5, 4, 19, 16);
                L(6, 9, 9, 12); L(9, 12, 6, 15);
                L(12, 15, 18, 15);
            } else if (t === "windows") {
                R(3, 5, 12, 10);
                R(9, 9, 12, 10);
            } else if (t === "panel") {
                L(4, 6, 20, 6); L(4, 12, 20, 12); L(4, 18, 14, 18);
            } else if (t === "keyboard") {
                R(2.5, 8, 19, 10);
                L(6, 11, 6, 11); L(9.5, 11, 9.5, 11); L(13, 11, 13, 11); L(16.5, 11, 16.5, 11);
                L(7.5, 15, 16.5, 15);
            } else if (t === "rotate") {
                // Flecha circular (refresh): arco con hueco arriba y punta calculada.
                var cxr = 12, cyr = 12, rr = 7.4;
                var a0 = -0.12 * Math.PI, a1 = 1.55 * Math.PI;
                ctx.beginPath();
                ctx.arc(cxr * s, cyr * s, rr * s, a0, a1, false);
                ctx.stroke();
                var ex = cxr + rr * Math.cos(a1), ey = cyr + rr * Math.sin(a1);
                var dirx = -Math.sin(a1), diry = Math.cos(a1);   // tangente
                var perx = -diry, pery = dirx;
                var la = 3.0, wa = 1.9;
                ctx.beginPath();
                ctx.moveTo((ex - dirx * la + perx * wa) * s, (ey - diry * la + pery * wa) * s);
                ctx.lineTo(ex * s, ey * s);
                ctx.lineTo((ex - dirx * la - perx * wa) * s, (ey - diry * la - pery * wa) * s);
                ctx.stroke();
            } else if (t === "play") {
                ctx.beginPath();
                ctx.moveTo(9 * s, 5.5 * s); ctx.lineTo(19 * s, 12 * s); ctx.lineTo(9 * s, 18.5 * s);
                ctx.closePath(); ctx.stroke();
            } else if (t === "globe") {
                // Navegador: ventana con barra superior y globo dentro.
                R(2.5, 3.5, 19, 17);
                L(2.5, 8, 21.5, 8);
                C(5.2, 5.7, 0.7);
                C(8.2, 5.7, 0.7);
                C(12, 14.8, 4.0);
                L(8.2, 14.8, 15.8, 14.8);
                ctx.beginPath();
                ctx.ellipse(12 * s, 14.8 * s, 1.8 * s, 4.0 * s, 0, 0, Math.PI * 2);
                ctx.stroke();
            } else if (t === "note") {
                R(5, 3.5, 14, 17);
                L(8.5, 8, 15.5, 8); L(8.5, 12, 15.5, 12); L(8.5, 16, 13, 16);
            } else if (t === "folder") {
                ctx.beginPath();
                ctx.moveTo(3 * s, 8 * s); ctx.lineTo(3 * s, 19 * s); ctx.lineTo(21 * s, 19 * s);
                ctx.lineTo(21 * s, 8 * s); ctx.lineTo(12 * s, 8 * s); ctx.lineTo(10 * s, 4.5 * s);
                ctx.lineTo(3 * s, 4.5 * s); ctx.closePath(); ctx.stroke();
            } else if (t === "image") {
                R(3, 4.5, 18, 15);
                C(8, 9.5, 1.7);
                L(3.5, 18.5, 9, 12.5); L(9, 12.5, 13, 16.5); L(13, 16.5, 16, 13.5); L(16, 13.5, 20.5, 18.5);
            } else if (t === "clock") {
                C(12, 12, 8.5);
                L(12, 12, 12, 7.5); L(12, 12, 15.8, 14);
            } else if (t === "battery") {
                R(2.5, 8, 16, 9);
                L(21, 11, 21, 14);
                L(5, 10.5, 5, 14.5); L(8, 10.5, 8, 14.5);
            } else if (t === "bell") {
                ctx.beginPath();
                ctx.moveTo(5 * s, 17 * s); ctx.lineTo(6.5 * s, 9 * s);
                ctx.quadraticCurveTo(12 * s, 3 * s, 17.5 * s, 9 * s);
                ctx.lineTo(19 * s, 17 * s); ctx.closePath(); ctx.stroke();
                L(10.5, 20, 13.5, 20); L(12, 4, 12, 2.5);
            } else if (t === "grid") {
                R(4, 4, 6, 6); R(14, 4, 6, 6); R(4, 14, 6, 6); R(14, 14, 6, 6);
            } else {
                C(12, 12, 7);
                C(12, 12, 2.2);
            }
            ctx.restore();
        }
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
    }
    onTipoChanged: lienzo.requestPaint()
    onColorChanged: lienzo.requestPaint()
    onGrosorChanged: lienzo.requestPaint()
}
