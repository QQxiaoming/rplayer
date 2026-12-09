import QtQuick
import QtQuick.Controls

Item {
    id: root
    implicitHeight: 1920
    implicitWidth: 1080
    readonly property real unit: width / 1080

    signal accepted(var title, var info)

    Rectangle {
        anchors.fill: parent
        color: "#0d1018"
    }

    Item {
        id: header
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: 240 * root.unit

        Text {
            anchors.left: parent.left
            anchors.leftMargin: 56 * root.unit
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 32 * root.unit
            text: qsTr("作品详情")
            color: "#f6f7fb"
            font.pixelSize: 64 * root.unit
            font.bold: true
        }

        Button {
            objectName: "infoSave"
            anchors.right: parent.right
            anchors.rightMargin: 56 * root.unit
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 30 * root.unit
            width: 150 * root.unit
            height: 72 * root.unit
            onClicked: root.accepted(titleInput.text, infoInput.text)
            contentItem: Text {
                text: qsTr("保存")
                color: "#21131b"
                font.pixelSize: 32 * root.unit
                font.bold: true
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }
            background: Rectangle {
                radius: height / 2
                color: parent.pressed ? "#d25d8e" : "#ec75a7"
            }
        }
    }

    Flickable {
        id: flickable
        objectName: "infoScroll"
        anchors.top: header.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        contentWidth: width
        contentHeight: content.height
        flickableDirection: Flickable.VerticalFlick
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        ScrollBar.vertical: ScrollBar {}

        Column {
            id: content
            width: flickable.width - 112 * root.unit
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 28 * root.unit

            Rectangle {
                width: 72 * root.unit
                height: 6 * root.unit
                radius: height / 2
                color: "#ec75a7"
            }

            Text {
                width: parent.width
                text: qsTr("编辑作品的标题和简介")
                color: "#8993a5"
                font.pixelSize: 32 * root.unit
                wrapMode: Text.Wrap
            }

            Rectangle {
                width: parent.width
                height: titleColumn.height + 64 * root.unit
                radius: 28 * root.unit
                color: "#191f2c"
                border.color: "#2b3445"
                border.width: Math.max(1, 2 * root.unit)

                Column {
                    id: titleColumn
                    anchors.top: parent.top
                    anchors.topMargin: 32 * root.unit
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width - 64 * root.unit
                    spacing: 24 * root.unit

                    Text {
                        text: qsTr("标题")
                        color: "#f6f7fb"
                        font.pixelSize: 40 * root.unit
                        font.bold: true
                    }

                    Item {
                        width: parent.width
                        height: 56 * root.unit

                        Text {
                            anchors.fill: parent
                            visible: titleInput.text.length === 0 && !titleInput.activeFocus
                            text: qsTr("添加标题")
                            color: "#768195"
                            font.pixelSize: 36 * root.unit
                        }

                        TextInput {
                            id: titleInput
                            objectName: "infoTitle"
                            anchors.fill: parent
                            color: "#d8dce7"
                            selectionColor: "#a94e78"
                            selectedTextColor: "white"
                            font.pixelSize: 36 * root.unit
                            maximumLength: 160
                            clip: true
                        }
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: infoColumn.height + 64 * root.unit
                radius: 28 * root.unit
                color: "#191f2c"
                border.color: "#2b3445"
                border.width: Math.max(1, 2 * root.unit)

                Column {
                    id: infoColumn
                    anchors.top: parent.top
                    anchors.topMargin: 32 * root.unit
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width - 64 * root.unit
                    spacing: 24 * root.unit

                    Text {
                        text: qsTr("简介")
                        color: "#f6f7fb"
                        font.pixelSize: 40 * root.unit
                        font.bold: true
                    }

                    Item {
                        width: parent.width
                        height: Math.max(260 * root.unit, infoInput.contentHeight)

                        Text {
                            width: parent.width
                            visible: infoInput.text.length === 0 && !infoInput.activeFocus
                            text: qsTr("添加作品简介")
                            color: "#768195"
                            font.pixelSize: 36 * root.unit
                        }

                        TextEdit {
                            id: infoInput
                            objectName: "infoDescription"
                            width: parent.width
                            height: parent.height
                            color: "#d8dce7"
                            selectionColor: "#a94e78"
                            selectedTextColor: "white"
                            font.pixelSize: 36 * root.unit
                            wrapMode: TextEdit.Wrap
                        }
                    }
                }
            }

            Item { width: 1; height: 56 * root.unit }
        }
    }

    function setInfo(title, info) {
        titleInput.text = title;
        infoInput.text = info;
        flickable.cancelFlick();
        flickable.contentY = 0;
    }
}
