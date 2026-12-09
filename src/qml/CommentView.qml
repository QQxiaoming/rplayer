import QtQuick
import QtQuick.Controls
import "JsonArrays.js" as JsonArrays

Item {
    id: root
    implicitHeight: 1920
    implicitWidth: 1080
    property string currUserName: ""
    readonly property real unit: width / 1080

    signal accepted(var commentList)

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
            text: qsTr("评论")
            color: "#f6f7fb"
            font.pixelSize: 64 * root.unit
            font.bold: true
        }

        Button {
            id: saveButton
            objectName: "commentSave"
            anchors.right: parent.right
            anchors.rightMargin: 56 * root.unit
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 30 * root.unit
            width: 150 * root.unit
            height: 72 * root.unit
            onClicked: root.saveComments()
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

        Button {
            objectName: "commentCompose"
            anchors.right: saveButton.left
            anchors.rightMargin: 20 * root.unit
            anchors.bottom: saveButton.bottom
            width: 180 * root.unit
            height: saveButton.height
            onClicked: inputList.positionViewAtEnd()
            contentItem: Text {
                text: qsTr("写评论")
                color: "#f3a5c5"
                font.pixelSize: 32 * root.unit
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }
            background: Rectangle {
                radius: height / 2
                color: parent.pressed ? "#553548" : "#332633"
            }
        }
    }

    ListView {
        id: inputList
        objectName: "commentList"
        anchors.top: header.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: 56 * root.unit
        anchors.rightMargin: 56 * root.unit
        clip: true
        spacing: 24 * root.unit
        boundsBehavior: Flickable.StopAtBounds
        model: ListModel { id: inputModel }
        ScrollBar.vertical: ScrollBar {}

        header: Column {
            width: inputList.width
            spacing: 16 * root.unit

            Rectangle {
                width: 72 * root.unit
                height: 6 * root.unit
                radius: height / 2
                color: "#ec75a7"
            }

            Text {
                width: parent.width
                text: inputModel.count > 1
                      ? qsTr("共 %1 条评论，可直接编辑").arg(inputModel.count - 1)
                      : qsTr("还没有评论，来留下第一条吧")
                color: "#8993a5"
                font.pixelSize: 32 * root.unit
                wrapMode: Text.Wrap
            }

            Item { width: 1; height: 6 * root.unit }
        }

        delegate: CommentItem {
            objectName: "commentDelegate"
            required property int index
            required property string name
            required property string icon
            required property string content
            width: inputList.width
            draft: index === inputModel.count - 1
            inputIcon: icon
            inputName: name
            inputContent: content
            onNameChangedByUser: function(value) { inputModel.setProperty(index, "name", value); }
            onContentChangedByUser: function(value) { inputModel.setProperty(index, "content", value); }
        }

        footer: Item {
            width: inputList.width
            height: 56 * root.unit
        }
    }

    function addComment(name, icon, content) {
        inputModel.append({"name": name, "icon": icon, "content": content});
    }

    function cleanComments() {
        inputModel.clear();
    }

    function setComment(list) {
        cleanComments();
        var comments = JsonArrays.values(list) || [];
        for (var i = 0; i < comments.length; ++i) {
            var comment = comments[i];
            if (comment && typeof comment === "object") {
                addComment(typeof comment.name === "string" ? comment.name : "",
                           typeof comment.icon === "string" ? comment.icon : "",
                           typeof comment.content === "string" ? comment.content : "");
            }
        }
        addComment("", "", "");
        inputList.cancelFlick();
        inputList.positionViewAtBeginning();
    }

    function saveComments() {
        var list = [];
        for (var i = 0; i < inputModel.count; ++i) {
            var item = inputModel.get(i);
            if (item.name === "" && item.content === "")
                continue;
            list.push({
                "name": item.name || root.currUserName || qsTr("匿名"),
                "icon": item.icon,
                "content": item.content
            });
        }
        root.accepted(list);
    }
}
