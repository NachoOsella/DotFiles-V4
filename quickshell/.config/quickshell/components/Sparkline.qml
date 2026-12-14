import QtQuick
import "../config"

// Area sparkline. `values` is drawn tinted; `secondary` (optional) is drawn as a plain line on top.
// With `autoScale` the ceiling follows the data; otherwise it is `maximum`.
Canvas {
    id: root

    property var values: []
    property var secondary: []
    property real maximum: 100
    property bool autoScale: false
    property real minimumScale: 1
    property color lineColor: Theme.accent
    property color fillColor: Theme.activeFill
    property color secondaryColor: Theme.grey2
    property int samples: 60

    implicitHeight: 40
    renderStrategy: Canvas.Cooperative

    onValuesChanged: requestPaint()
    onSecondaryChanged: requestPaint()
    onLineColorChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    function ceiling(): real {
        if (!autoScale)
            return Math.max(0.001, maximum);
        let top = minimumScale;
        for (const v of values)
            top = Math.max(top, v);
        for (const v of secondary)
            top = Math.max(top, v);
        return top * 1.15;
    }

    function points(data: var, top: real): var {
        const step = width / Math.max(1, samples - 1);
        const offset = samples - data.length;
        const result = [];
        for (let i = 0; i < data.length; i++)
            result.push([(offset + i) * step, height - 1 - Math.max(0, Math.min(1, data[i] / top)) * (height - 2)]);
        return result;
    }

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        if (!values || values.length < 2)
            return;
        const top = ceiling();
        const main = points(values, top);
        ctx.beginPath();
        ctx.moveTo(main[0][0], height);
        for (const p of main)
            ctx.lineTo(p[0], p[1]);
        ctx.lineTo(main[main.length - 1][0], height);
        ctx.closePath();
        ctx.fillStyle = fillColor;
        ctx.fill();
        ctx.beginPath();
        for (let i = 0; i < main.length; i++) {
            if (i === 0)
                ctx.moveTo(main[i][0], main[i][1]);
            else
                ctx.lineTo(main[i][0], main[i][1]);
        }
        ctx.lineWidth = 1.5;
        ctx.lineJoin = "round";
        ctx.strokeStyle = lineColor;
        ctx.stroke();
        if (secondary && secondary.length > 1) {
            const second = points(secondary, top);
            ctx.beginPath();
            for (let i = 0; i < second.length; i++) {
                if (i === 0)
                    ctx.moveTo(second[i][0], second[i][1]);
                else
                    ctx.lineTo(second[i][0], second[i][1]);
            }
            ctx.strokeStyle = secondaryColor;
            ctx.stroke();
        }
    }
}
