import QtQuick
import QtQuick.Controls

Item {
    id: root
    implicitWidth: 1080
    height: card.height

    property string inputIcon: ""
    property string inputName: ""
    property string inputContent: ""
    property bool draft: false
    property alias itemIcon: avatar.source
    property alias itemName: nameInput.text
    property alias itemContent: contentInput.text
    readonly property real unit: width / 968
    property bool initialized: false

    signal nameChangedByUser(string value)
    signal contentChangedByUser(string value)

    Component.onCompleted: initialized = true

    Rectangle {
        id: card
        width: parent.width
        height: cardContent.height + 64 * root.unit
        radius: 28 * root.unit
        color: "#191f2c"
        border.color: "#2b3445"
        border.width: Math.max(1, 2 * root.unit)

        Column {
            id: cardContent
            anchors.top: parent.top
            anchors.topMargin: 32 * root.unit
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width - 64 * root.unit
            spacing: 22 * root.unit

            Row {
                width: parent.width
                spacing: 22 * root.unit

                Rectangle {
                    width: 76 * root.unit
                    height: width
                    radius: width / 2
                    color: "#403043"
                    clip: true

                    Text {
                        anchors.centerIn: parent
                        visible: avatar.status !== Image.Ready
                        text: root.inputName ? root.inputName.charAt(0).toUpperCase() : "?"
                        color: "#f3a5c5"
                        font.pixelSize: 36 * root.unit
                        font.bold: true
                    }

                    Image {
                        id: avatar
                        anchors.fill: parent
                        source: root.inputIcon
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }
                }

                Column {
                    width: parent.width - 98 * root.unit
                    spacing: 7 * root.unit

                    Text {
                        text: root.draft ? qsTr("添加评论") : qsTr("评论者")
                        color: "#8993a5"
                        font.pixelSize: 27 * root.unit
                    }

                    Item {
                        width: parent.width
                        height: Math.max(48 * root.unit, nameInput.implicitHeight)

                        Text {
                            anchors.fill: parent
                            visible: nameInput.text.length === 0 && !nameInput.activeFocus
                            text: root.draft ? qsTr("昵称（留空使用当前用户）") : qsTr("昵称")
                            color: "#768195"
                            font.pixelSize: 35 * root.unit
                            elide: Text.ElideRight
                        }

                        TextInput {
                            id: nameInput
                            objectName: "commentName"
                            anchors.fill: parent
                            text: root.inputName
                            color: "#f6f7fb"
                            selectionColor: "#a94e78"
                            selectedTextColor: "white"
                            font.pixelSize: 35 * root.unit
                            font.bold: true
                            maximumLength: 160
                            clip: true
                            onTextChanged: if (root.initialized) root.nameChangedByUser(text)
                        }
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: 1
                color: "#30394a"
            }

            Item {
                width: parent.width
                height: Math.max(70 * root.unit, contentInput.contentHeight)

                Text {
                    width: parent.width
                    visible: contentInput.text.length === 0 && !contentInput.activeFocus
                    text: root.draft ? qsTr("写下你的评论…") : qsTr("填写评论内容")
                    color: "#768195"
                    font.pixelSize: 34 * root.unit
                    wrapMode: Text.Wrap
                }

                TextEdit {
                    id: contentInput
                    objectName: "commentContent"
                    width: parent.width
                    height: Math.max(parent.height, contentHeight)
                    text: root.inputContent
                    color: "#d8dce7"
                    selectionColor: "#a94e78"
                    selectedTextColor: "white"
                    font.pixelSize: 34 * root.unit
                    wrapMode: TextEdit.Wrap
                    onTextChanged: if (root.initialized) root.contentChangedByUser(text)
                }
            }
        }
    }
}
