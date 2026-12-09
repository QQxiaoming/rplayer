import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtMultimedia

Item {
    implicitWidth : 1080
    implicitHeight : 1920

    property alias videoView: videoOutput
    property alias imageView: imageOutput
    property real playbackRate: 1.0

    VideoOutput {
        id: videoOutput
        anchors.fill: parent
        visible: false
        z: 1
    }

    Item {
        id: imageOutput
        property var sourceList: []
        property int index: 0
        property int targetIndex: 0
        property real dragOffset: 0
        property bool start: false
        property bool playing: false
        property bool dragging: false
        property bool committing: false
        readonly property bool animating: slideAnimation.running

        anchors.fill: parent
        clip: true
        visible: false
        z: 1

        Image {
            objectName: "previousImage"
            x: imageOutput.dragOffset - imageOutput.width
            width: imageOutput.width
            height: imageOutput.height
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            visible: imageOutput.sourceList.length > 1
            source: visible ? imageOutput.sourceList[imageOutput.dragOffset > 0 && imageOutput.committing
                    ? imageOutput.targetIndex
                    : (imageOutput.index - 1 + imageOutput.sourceList.length) % imageOutput.sourceList.length] : ""
        }

        Image {
            objectName: "currentImage"
            x: imageOutput.dragOffset
            width: imageOutput.width
            height: imageOutput.height
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            source: imageOutput.sourceList.length ? imageOutput.sourceList[imageOutput.index] : ""
        }

        Image {
            objectName: "nextImage"
            x: imageOutput.dragOffset + imageOutput.width
            width: imageOutput.width
            height: imageOutput.height
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            visible: imageOutput.sourceList.length > 1
            source: visible ? imageOutput.sourceList[imageOutput.dragOffset < 0 && imageOutput.committing
                    ? imageOutput.targetIndex
                    : (imageOutput.index + 1) % imageOutput.sourceList.length] : ""
        }

        NumberAnimation {
            id: slideAnimation
            target: imageOutput
            property: "dragOffset"
            duration: 240
            easing.type: Easing.OutCubic
            onFinished: {
                if (imageOutput.committing) {
                    imageOutput.index = imageOutput.targetIndex;
                }
                imageOutput.committing = false;
                imageOutput.dragOffset = 0;
                imageOutput.restartTimer();
            }
        }

        Rectangle {
            id: mask
            width: parent.width-20
            height: 20
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 30
            color: "transparent"

            Row {
                Repeater {
                    model: imageOutput.sourceList.length
                    Rectangle {
                        width: mask.width / imageOutput.sourceList.length
                        height: mask.height
                        color: "white"
                        border.color: "black"
                        radius: 10
                        z: 2
                        opacity: index === imageOutput.index ? 1.0 : 0.3
                        MultiPointTouchArea {
                            anchors.fill: parent
                            enabled: imageOutput.visible
                            onReleased: function(touchPoints) {
                                if (touchPoints.length === 1) {
                                    imageOutput.goTo(index, index > imageOutput.index);
                                }
                            }
                        }
                    }
                }
            }
        }

        Timer {
            id : timer
            interval: 3*1000/imageOutput.parent.playbackRate
            repeat: true
            onTriggered: imageOutput.next(true)
        }

        function restartTimer() {
            if (start && playing && !dragging && !animating && sourceList.length > 1) {
                timer.restart();
            }
        }

        function drag(offset) {
            if (!start || sourceList.length < 2 || animating) {
                return;
            }
            dragging = true;
            timer.stop();
            dragOffset = Math.max(-width, Math.min(width, offset));
        }

        function cancelDrag() {
            if (!dragging) {
                return;
            }
            dragging = false;
            committing = false;
            if (dragOffset === 0) {
                restartTimer();
            } else {
                slideAnimation.to = 0;
                slideAnimation.start();
            }
        }

        function goTo(target, forward) {
            if (!start || sourceList.length < 2 || animating || target === index) {
                cancelDrag();
                return;
            }
            timer.stop();
            dragging = false;
            targetIndex = target;
            committing = true;
            slideAnimation.to = forward ? -width : width;
            slideAnimation.start();
        }

        function next(direction) {
            if (start && sourceList.length > 1) {
                var step = direction ? 1 : -1;
                goTo((index + step + sourceList.length) % sourceList.length, direction);
            }
        }

        function play() {
            if (arguments.length === 0) {
                playing = true;
                restartTimer();
            } else if (arguments.length === 1) {
                stop();
                sourceList = arguments[0];
                start = true;
                playing = true;
                restartTimer();
            } else {
                console.error("Invalid arguments for play function");
            }
        }

        function pause() {
            playing = false;
            timer.stop();
        }

        function stop() {
            slideAnimation.stop();
            index = 0;
            targetIndex = 0;
            dragOffset = 0;
            start = false;
            playing = false;
            dragging = false;
            committing = false;
            sourceList = [];
            timer.stop();
        }
    }
}
