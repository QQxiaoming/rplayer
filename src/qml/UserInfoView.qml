import QtQuick
import QtQuick.Controls
import "JsonArrays.js" as JsonArrays

Item {
    id: root
    implicitHeight: 1920
    implicitWidth: 1080

    property bool userInfoVisible: false
    property bool userAttrVisible: false
    property var images: []
    property var attributes: []
    property string userName: ""
    property string userInfo: ""
    readonly property real unit: width / 1080

    Rectangle {
        anchors.fill: parent
        color: "#0d1018"
    }

    Flickable {
        id: flickable
        objectName: "profileScroll"
        anchors.fill: parent
        contentWidth: width
        contentHeight: content.height
        flickableDirection: Flickable.VerticalFlick
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ScrollBar.vertical: ScrollBar {}

        Column {
            id: content
            width: parent.width
            spacing: 0

            Item {
                width: parent.width
                height: 110 * root.unit
            }

            Item {
                width: parent.width
                height: gallery.height

                Rectangle {
                    id: gallery
                    objectName: "profileGallery"
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width - 96 * root.unit
                    height: Math.min(width * 0.92, root.height * 0.58)
                    radius: 32 * root.unit
                    color: "#1d2331"
                    clip: true

                    SwipeView {
                        id: imagesView
                        objectName: "profileImages"
                        anchors.fill: parent
                        interactive: false
                        clip: true

                        Repeater {
                            model: root.images
                            delegate: Image {
                                id: profileImage
                                required property var modelData
                                source: modelData
                                fillMode: Image.PreserveAspectFit
                                asynchronous: true

                                Text {
                                    anchors.centerIn: parent
                                    visible: profileImage.status === Image.Error
                                    text: qsTr("图片无法加载")
                                    color: "#8993a5"
                                    font.pixelSize: 40 * root.unit
                                }
                            }
                        }
                    }

                    MultiPointTouchArea {
                        anchors.fill: parent
                        enabled: imagesView.count > 1
                        maximumTouchPoints: 1
                        onGestureStarted: function(gesture) {
                            var point = gesture.touchPoints[0];
                            if (Math.abs(point.x - point.startX) > Math.abs(point.y - point.startY))
                                gesture.grab();
                        }
                        onReleased: function(points) {
                            if (points.length !== 1) return;
                            var point = points[0];
                            var dx = point.x - point.startX;
                            if (Math.abs(dx) > gallery.width * 0.1
                                    && Math.abs(dx) > Math.abs(point.y - point.startY)) {
                                imagesView.currentIndex = (imagesView.currentIndex
                                    + (dx < 0 ? 1 : -1) + imagesView.count) % imagesView.count;
                            }
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: root.images.length === 0
                        text: qsTr("暂无头像")
                        color: "#8993a5"
                        font.pixelSize: 40 * root.unit
                    }

                    Rectangle {
                        visible: imagesView.count > 1
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.margins: 28 * root.unit
                        width: imageCount.implicitWidth + 32 * root.unit
                        height: 54 * root.unit
                        radius: height / 2
                        color: "#aa10131b"

                        Text {
                            id: imageCount
                            anchors.centerIn: parent
                            text: (imagesView.currentIndex + 1) + " / " + imagesView.count
                            color: "white"
                            font.pixelSize: 28 * root.unit
                        }
                    }
                }
            }

            Column {
                width: parent.width - 112 * root.unit
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 28 * root.unit

                Item { width: 1; height: 12 * root.unit }

                Text {
                    width: parent.width
                    text: root.userName || qsTr("未命名作者")
                    color: "#f6f7fb"
                    font.pixelSize: 64 * root.unit
                    font.bold: true
                    wrapMode: Text.Wrap
                }

                Rectangle {
                    width: 72 * root.unit
                    height: 6 * root.unit
                    radius: height / 2
                    color: "#ec75a7"
                }

                Rectangle {
                    width: parent.width
                    height: bioColumn.height + 64 * root.unit
                    radius: 28 * root.unit
                    color: "#191f2c"
                    border.color: "#2b3445"
                    border.width: Math.max(1, 2 * root.unit)

                    Column {
                        id: bioColumn
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.top: parent.top
                        anchors.topMargin: 32 * root.unit
                        width: parent.width - 64 * root.unit
                        spacing: 20 * root.unit

                        Text {
                            text: qsTr("关于作者")
                            color: "#f6f7fb"
                            font.pixelSize: 42 * root.unit
                            font.bold: true
                        }

                        Text {
                            objectName: "profileBio"
                            width: parent.width
                            text: !root.userInfo ? qsTr("暂无简介")
                                  : root.userInfoVisible ? root.userInfo : qsTr("简介已隐藏")
                            color: root.userInfoVisible ? "#d8dce7" : "#8993a5"
                            font.pixelSize: 34 * root.unit
                            lineHeight: 1.35
                            wrapMode: Text.WrapAnywhere
                        }

                        Button {
                            objectName: "profileBioToggle"
                            visible: root.userInfo !== ""
                            width: bioLabel.implicitWidth + 48 * root.unit
                            height: 68 * root.unit
                            onClicked: root.userInfoVisible = !root.userInfoVisible
                            contentItem: Text {
                                id: bioLabel
                                text: root.userInfoVisible ? qsTr("收起简介") : qsTr("查看简介")
                                color: "#f3a5c5"
                                font.pixelSize: 30 * root.unit
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                            background: Rectangle {
                                radius: height / 2
                                color: parent.pressed ? "#553548" : "#332633"
                            }
                        }
                    }
                }

                Rectangle {
                    width: parent.width
                    height: attrColumn.height + 64 * root.unit
                    radius: 28 * root.unit
                    color: "#191f2c"
                    border.color: "#2b3445"
                    border.width: Math.max(1, 2 * root.unit)

                    Column {
                        id: attrColumn
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.top: parent.top
                        anchors.topMargin: 32 * root.unit
                        width: parent.width - 64 * root.unit
                        spacing: 20 * root.unit

                        Text {
                            text: qsTr("作者属性")
                            color: "#f6f7fb"
                            font.pixelSize: 42 * root.unit
                            font.bold: true
                        }

                        Text {
                            visible: !root.userAttrVisible || root.attributes.length === 0
                            text: root.attributes.length === 0 ? qsTr("暂无属性")
                                  : qsTr("属性已隐藏")
                            color: "#8993a5"
                            font.pixelSize: 34 * root.unit
                        }

                        Canvas {
                            id: chart
                            objectName: "profileChart"
                            width: parent.width
                            height: width
                            visible: root.userAttrVisible && root.attributes.length > 0

                            onPaint: {
                                var ctx = getContext("2d");
                                ctx.clearRect(0, 0, width, height);
                                var count = root.attributes.length;
                                if (!count) return;
                                var cx = width / 2;
                                var cy = height / 2;
                                var radius = width * 0.31;
                                var angleStep = Math.PI * 2 / count;
                                ctx.lineWidth = Math.max(1, 2 * root.unit);
                                ctx.strokeStyle = "#445063";
                                for (var level = 1; level <= 4; ++level) {
                                    ctx.beginPath();
                                    for (var i = 0; i < count; ++i) {
                                        var angle = -Math.PI / 2 + angleStep * i;
                                        var x = cx + Math.cos(angle) * radius * level / 4;
                                        var y = cy + Math.sin(angle) * radius * level / 4;
                                        if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
                                    }
                                    ctx.closePath();
                                    ctx.stroke();
                                }
                                for (var axis = 0; axis < count; ++axis) {
                                    var a = -Math.PI / 2 + angleStep * axis;
                                    ctx.beginPath();
                                    ctx.moveTo(cx, cy);
                                    ctx.lineTo(cx + Math.cos(a) * radius, cy + Math.sin(a) * radius);
                                    ctx.stroke();
                                }
                                ctx.beginPath();
                                for (var point = 0; point < count; ++point) {
                                    var p = -Math.PI / 2 + angleStep * point;
                                    var value = Number(root.attributes[point].value);
                                    value = isFinite(value) ? Math.max(0, Math.min(1, value)) : 0;
                                    var px = cx + Math.cos(p) * radius * value;
                                    var py = cy + Math.sin(p) * radius * value;
                                    if (point === 0) ctx.moveTo(px, py); else ctx.lineTo(px, py);
                                }
                                ctx.closePath();
                                ctx.fillStyle = "rgba(236, 117, 167, 0.42)";
                                ctx.fill();
                                ctx.strokeStyle = "#ec75a7";
                                ctx.stroke();
                                ctx.fillStyle = "#d8dce7";
                                ctx.font = (28 * root.unit) + "px sans-serif";
                                ctx.textAlign = "center";
                                ctx.textBaseline = "middle";
                                for (var label = 0; label < count; ++label) {
                                    var la = -Math.PI / 2 + angleStep * label;
                                    var name = String(root.attributes[label].name || "");
                                    var lx = cx + Math.cos(la) * radius * 1.28;
                                    var ly = cy + Math.sin(la) * radius * 1.28;
                                    ctx.fillText(name, lx, ly, width * 0.3);
                                }
                            }
                            onVisibleChanged: if (visible) requestPaint()
                            onWidthChanged: requestPaint()
                        }

                        Button {
                            objectName: "profileAttrToggle"
                            visible: root.attributes.length > 0
                            width: attrLabel.implicitWidth + 48 * root.unit
                            height: 68 * root.unit
                            onClicked: root.userAttrVisible = !root.userAttrVisible
                            contentItem: Text {
                                id: attrLabel
                                text: root.userAttrVisible ? qsTr("收起属性") : qsTr("查看属性")
                                color: "#f3a5c5"
                                font.pixelSize: 30 * root.unit
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                            background: Rectangle {
                                radius: height / 2
                                color: parent.pressed ? "#553548" : "#332633"
                            }
                        }
                    }
                }

                Item { width: 1; height: 36 * root.unit }
            }
        }
    }

    function setInfo(info) {
        images = typeof info.image === "string" && info.image !== ""
                ? [info.image] : (JsonArrays.values(info.image) || []);
        userName = typeof info.name === "string" ? info.name : "";
        userInfo = typeof info.info === "string" ? info.info : "";
        attributes = (JsonArrays.values(info.attr) || []).filter(function(attribute) {
            return attribute && typeof attribute === "object";
        });
        imagesView.currentIndex = 0;
        flickable.cancelFlick();
        flickable.contentY = 0;
        userInfoVisible = false;
        userAttrVisible = false;
        chart.requestPaint();
    }
}
