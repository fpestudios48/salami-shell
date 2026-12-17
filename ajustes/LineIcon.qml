// LineIcon.qml — iconos de trazo limpio (estilo Sailfish) para SALAMI.
// Sin materiales de terceros: cada icono se dibuja con Canvas sobre una rejilla
// de 24x24, solo trazos (y rellenos minimos de estado), color de acento, sin adorno.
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
            ctx.fillStyle = raiz.color;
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
            function RR(x, y, w, h, r) {
                ctx.beginPath();
                ctx.moveTo((x + r) * s, y * s);
                ctx.lineTo((x + w - r) * s, y * s);
                ctx.quadraticCurveTo((x + w) * s, y * s, (x + w) * s, (y + r) * s);
                ctx.lineTo((x + w) * s, (y + h - r) * s);
                ctx.quadraticCurveTo((x + w) * s, (y + h) * s, (x + w - r) * s, (y + h) * s);
                ctx.lineTo((x + r) * s, (y + h) * s);
                ctx.quadraticCurveTo(x * s, (y + h) * s, x * s, (y + h - r) * s);
                ctx.lineTo(x * s, (y + r) * s);
                ctx.quadraticCurveTo(x * s, y * s, (x + r) * s, y * s);
                ctx.closePath(); ctx.stroke();
            }
            function C(cx, cy, r) {
                ctx.beginPath(); ctx.arc(cx * s, cy * s, r * s, 0, Math.PI * 2); ctx.stroke();
            }
            function D(cx, cy, r) {
                ctx.beginPath(); ctx.arc(cx * s, cy * s, r * s, 0, Math.PI * 2); ctx.fill();
            }
            function A(cx, cy, r, a0, a1, ccw) {
                ctx.beginPath(); ctx.arc(cx * s, cy * s, r * s, a0, a1, ccw || false); ctx.stroke();
            }
            var t = raiz.tipo;
            if (t === "gear") {
                // Contorno de engranaje de 8 dientes (poligono redondeado por los joins)
                var gro = 8.2, gri = 6.4, gteeth = 8, gtf = 0.40;
                var gstep = 2 * Math.PI / gteeth, ghalf = gstep * gtf / 2;
                ctx.beginPath();
                for (var gi = 0; gi < gteeth; gi++) {
                    var ga = gi * gstep;
                    for (var gk = 0; gk < 3; gk++) {
                        var gang = ga - ghalf + (2 * ghalf) * gk / 2;
                        var gpx = 12 + gro * Math.cos(gang), gpy = 12 + gro * Math.sin(gang);
                        if (gi === 0 && gk === 0) ctx.moveTo(gpx * s, gpy * s);
                        else ctx.lineTo(gpx * s, gpy * s);
                    }
                    var gg0 = ga + ghalf, gg1 = ga + gstep - ghalf;
                    for (var gk2 = 0; gk2 < 3; gk2++) {
                        var gang2 = gg0 + (gg1 - gg0) * gk2 / 2;
                        ctx.lineTo((12 + gri * Math.cos(gang2)) * s, (12 + gri * Math.sin(gang2)) * s);
                    }
                }
                ctx.closePath(); ctx.stroke();
                C(12, 12, 3.0);
            } else if (t === "camera") {
                RR(3, 7, 18, 12.5, 2.2);
                L(8.5, 7, 9.7, 5); L(9.7, 5, 14.3, 5); L(14.3, 5, 15.5, 7);
                C(12, 13.4, 3.4);
            } else if (t === "terminal") {
                RR(3, 4.5, 18, 15, 2.4);
                L(7.5, 9.5, 10, 12); L(10, 12, 7.5, 14.5);
                L(12.5, 14.5, 16.5, 14.5);
            } else if (t === "windows") {
                R(3, 5, 12, 10);
                R(9, 9, 12, 10);
            } else if (t === "panel") {
                L(4, 6, 20, 6); L(4, 12, 20, 12); L(4, 18, 14, 18);
            } else if (t === "keyboard") {
                RR(2.5, 6.5, 19, 11, 2.2);
                D(6.3, 10.4, 0.55); D(9.7, 10.4, 0.55); D(13.1, 10.4, 0.55); D(16.5, 10.4, 0.55);
                L(7.2, 14.2, 16.8, 14.2);
            } else if (t === "rotate") {
                // Flecha circular (refresh): arco con hueco y punta calculada.
                var cxr = 12, cyr = 12, rr = 7.4;
                var a0 = -0.12 * Math.PI, a1 = 1.55 * Math.PI;
                ctx.beginPath();
                ctx.arc(cxr * s, cyr * s, rr * s, a0, a1, false);
                ctx.stroke();
                var ex = cxr + rr * Math.cos(a1), ey = cyr + rr * Math.sin(a1);
                var dirx = -Math.sin(a1), diry = Math.cos(a1);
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
                RR(2.5, 3.5, 19, 17, 2.5);
                L(2.5, 8, 21.5, 8);
                D(5.2, 5.7, 0.7); D(8.2, 5.7, 0.7);
                C(12, 14.8, 4.0);
                L(8.2, 14.8, 15.8, 14.8);
                ctx.beginPath();
                ctx.ellipse(12 * s, 14.8 * s, 1.8 * s, 4.0 * s, 0, 0, Math.PI * 2);
                ctx.stroke();
            } else if (t === "note") {
                RR(5, 3.5, 14, 17, 2.0);
                L(8.5, 8, 15.5, 8); L(8.5, 12, 15.5, 12); L(8.5, 16, 13, 16);
            } else if (t === "folder") {
                ctx.beginPath();
                ctx.moveTo(3 * s, 8 * s); ctx.lineTo(3 * s, 19 * s); ctx.lineTo(21 * s, 19 * s);
                ctx.lineTo(21 * s, 8 * s); ctx.lineTo(12 * s, 8 * s); ctx.lineTo(10 * s, 4.5 * s);
                ctx.lineTo(3 * s, 4.5 * s); ctx.closePath(); ctx.stroke();
            } else if (t === "image") {
                RR(3, 4.5, 18, 15, 2.2);
                C(8.2, 9.6, 1.6);
                L(3.5, 17.5, 9, 12); L(9, 12, 13, 15.6); L(13, 15.6, 16.2, 13); L(16.2, 13, 20.5, 17.5);
            } else if (t === "clock") {
                C(12, 12, 8.5);
                L(12, 12, 12, 7.5); L(12, 12, 15.8, 14);
            } else if (t === "battery") {
                RR(2.5, 7, 16, 10, 2.4);
                L(21, 10.2, 21, 13.8);
                ctx.globalAlpha = 0.55;
                ctx.fillRect(5.2 * s, 9.6 * s, 6.2 * s, 4.8 * s);
                ctx.globalAlpha = 1.0;
            } else if (t === "bell") {
                ctx.beginPath();
                ctx.moveTo(6.5 * s, 17.5 * s);
                ctx.lineTo(17.5 * s, 17.5 * s);
                ctx.lineTo(15.9 * s, 15.2 * s);
                ctx.lineTo(15.9 * s, 11.1 * s);
                ctx.quadraticCurveTo(15.9 * s, 7.2 * s, 12 * s, 7.2 * s);
                ctx.quadraticCurveTo(8.1 * s, 7.2 * s, 8.1 * s, 11.1 * s);
                ctx.lineTo(8.1 * s, 15.2 * s);
                ctx.closePath(); ctx.stroke();
                L(10.2, 20, 13.8, 20);
            } else if (t === "grid") {
                RR(4, 4, 6.5, 6.5, 1.6); RR(13.5, 4, 6.5, 6.5, 1.6);
                RR(4, 13.5, 6.5, 6.5, 1.6); RR(13.5, 13.5, 6.5, 6.5, 1.6);
            } else if (t === "bluetooth") {
                L(7.5, 7.5, 16.5, 16.5); L(16.5, 16.5, 12, 21); L(12, 21, 12, 3);
                L(12, 3, 16.5, 7.5); L(16.5, 7.5, 7.5, 16.5);
            } else if (t === "capture") {
                // Visor de captura: esquinas + punto central (no confundir con camara)
                ctx.beginPath();
                ctx.moveTo(4 * s, 9 * s); ctx.lineTo(4 * s, 5.8 * s);
                ctx.quadraticCurveTo(4 * s, 4 * s, 5.8 * s, 4 * s); ctx.lineTo(9 * s, 4 * s);
                ctx.stroke();
                ctx.beginPath();
                ctx.moveTo(15 * s, 4 * s); ctx.lineTo(18.2 * s, 4 * s);
                ctx.quadraticCurveTo(20 * s, 4 * s, 20 * s, 5.8 * s); ctx.lineTo(20 * s, 9 * s);
                ctx.stroke();
                ctx.beginPath();
                ctx.moveTo(20 * s, 15 * s); ctx.lineTo(20 * s, 18.2 * s);
                ctx.quadraticCurveTo(20 * s, 20 * s, 18.2 * s, 20 * s); ctx.lineTo(15 * s, 20 * s);
                ctx.stroke();
                ctx.beginPath();
                ctx.moveTo(9 * s, 20 * s); ctx.lineTo(5.8 * s, 20 * s);
                ctx.quadraticCurveTo(4 * s, 20 * s, 4 * s, 18.2 * s); ctx.lineTo(4 * s, 15 * s);
                ctx.stroke();
                C(12, 12, 2.6);
            } else if (t === "wifi") {
                A(12, 18.39, 13, -135 * Math.PI / 180, -45 * Math.PI / 180, false);
                A(12, 18.68, 8.4, -135.6 * Math.PI / 180, -44.4 * Math.PI / 180, false);
                A(12, 19.06, 4, -135 * Math.PI / 180, -45 * Math.PI / 180, false);
                D(12, 19, 1.0);
            } else if (t === "slider") {
                L(12, 3, 12, 21);
                L(8.5, 6.5, 12, 3); L(12, 3, 15.5, 6.5);
                L(8.5, 17.5, 12, 21); L(12, 21, 15.5, 17.5);
            } else if (t === "theme") {
                C(12, 12, 7.6);
                ctx.beginPath();
                ctx.arc(12 * s, 12 * s, 7.6 * s, -Math.PI / 2, Math.PI / 2, false);
                ctx.closePath(); ctx.fill();
            } else if (t === "lock") {
                RR(5.5, 10.3, 13, 9.7, 2.2);
                ctx.beginPath();
                ctx.moveTo(8.5 * s, 10.3 * s); ctx.lineTo(8.5 * s, 8 * s);
                ctx.quadraticCurveTo(8.5 * s, 4.5 * s, 12 * s, 4.5 * s);
                ctx.quadraticCurveTo(15.5 * s, 4.5 * s, 15.5 * s, 8 * s);
                ctx.lineTo(15.5 * s, 10.3 * s);
                ctx.stroke();
            } else if (t === "lang") {
                C(12, 12, 8);
                L(4, 12, 20, 12);
                ctx.beginPath();
                ctx.ellipse(12 * s, 12 * s, 3.4 * s, 8 * s, 0, 0, Math.PI * 2);
                ctx.stroke();
            } else if (t === "focus") {
                C(12, 12, 5.2);
                C(12, 12, 1.2);
                L(12, 2.5, 12, 5.5); L(12, 18.5, 12, 21.5);
                L(2.5, 12, 5.5, 12); L(18.5, 12, 21.5, 12);
            } else if (t === "back") {
                L(14.5, 5, 7.5, 12); L(7.5, 12, 14.5, 19);
            } else if (t === "next") {
                L(9.5, 5, 16.5, 12); L(16.5, 12, 9.5, 19);
            } else if (t === "close") {
                L(6, 6, 18, 18); L(18, 6, 6, 18);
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
