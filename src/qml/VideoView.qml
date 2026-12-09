import QtQuick
import QtQuick.Controls
import QtMultimedia
import "JsonArrays.js" as JsonArrays

Item {
    implicitHeight : 1920
    implicitWidth : 1080

    property int slideThreshold: 100
    property int chickThreshold: 40
    property int currentIndex: 0
    property string mediaJsonUrl: ""
    property string userJsonUrl: ""
    property string filtered_title: ""
    property string filtered_info: ""
    property string currMediaJsonDirUrl: ""
    property string currUserName: ""
    property var mediaData: []
    property var userData: []
    property int jsonRequestSequence: 0
    property var pendingJsonRequests: ({})
    property var latestJsonRequest: ({})

    signal showInfoDialog(var title, var info)
    signal showUserInfoDialog(var info)
    signal showCommentDialog(var info)
    signal fullScreened(var enable)

    function showNotification(mainTitle, subTitle, themeColor) {
        notification.mainTitle = mainTitle;
        notification.subTitle = subTitle;
        notification.themeColor = themeColor;
        notification.opacity = 1.0;
        notificationTimer.restart();
    }

    function beginJsonRead(url, kind, jsonPath) {
        var requestId = String(++jsonRequestSequence);
        var pending = Object.assign({}, pendingJsonRequests);
        pending[requestId] = {kind: kind, url: url};
        pendingJsonRequests = pending;

        var latest = Object.assign({}, latestJsonRequest);
        latest[kind] = requestId;
        latestJsonRequest = latest;
        rPlayerDataReader.loadJsonUrl(url, requestId, jsonPath || "");
    }

    function jsonArrayValues(value) {
        return JsonArrays.values(value);
    }

    Connections {
        target: rPlayerDataReader

        function onJsonReadFinished(requestId, jsonData, error) {
            var request = pendingJsonRequests[requestId];
            if (!request) {
                return;
            }

            var pending = Object.assign({}, pendingJsonRequests);
            delete pending[requestId];
            pendingJsonRequests = pending;

            if (latestJsonRequest[request.kind] !== requestId) {
                return;
            }
            if (request.kind === "media") {
                applyMediaJson(request.url, jsonData, error);
            } else if (request.kind === "user") {
                applyUserJson(request.url, jsonData, error);
            } else if (request.kind === "userInfo") {
                applyUserInfoJson(jsonData, error);
            }
        }
    }

    function readMediaJsonUrl(url) {
        if(url === "") {
            latestJsonRequest = Object.assign({}, latestJsonRequest, {media: ""});
            mediaData = [];
            mediaJsonUrl = "";
            currentIndex = 0;
            videoPlayer.stop();
            videoTitle.text = "\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_";
            videoInfo.text = "\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\n\n\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\n\n\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\n\n\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\n\n";
            videoIcon.source = fontIcon ? fontIcon.getIcon("0xf110","Default",videoIcon.radius*2) : ""
            videoIcon2.visible = false;
            likeNum.text = "0";
            bookMarkNum.text = "0";
            starNum.text = "0";
            filtered_title = "";
            filtered_info = "";
            currMediaJsonDirUrl = "";
            showNotification("已清空媒体数据", "请加载新的媒体JSON文件", "#6b7280");
            return;
        }
        beginJsonRead(url, "media", "");
    }

    function readMediaJsonData(jsonText) {
        beginJsonRead(jsonText, "media", "");
    }

    function applyMediaJson(url, jsonData, error) {
        var sourceItems = jsonData ? jsonArrayValues(jsonData.list) : null;
        if (error || !sourceItems) {
            showNotification("媒体数据加载失败", error || "JSON缺少有效的list数组", "#ef4444");
            return;
        }

        var items = sourceItems.filter(function(item) {
            var paths = item ? jsonArrayValues(item.path) : null;
            return item && typeof item === "object"
                && (typeof item.path === "string"
                    || (paths && paths.length > 0));
        });
        if (!items.length) {
            showNotification("媒体数据为空", "未找到可播放的媒体内容", "#f59e0b");
            return;
        }

        for (var item of items) {
            if (typeof item.path !== "string") {
                item.path = jsonArrayValues(item.path);
            }
            if (typeof item.title !== "string") {
                item.title = "";
            }
            if (typeof item.info !== "string") {
                item.info = "";
            }
        }
        for (var i = items.length - 1; i > 0; --i) {
            var swapIndex = Math.floor(Math.random() * (i + 1));
            var item = items[i];
            items[i] = items[swapIndex];
            items[swapIndex] = item;
        }

        updateFilteredTitle("");
        updateFilteredInfo("");
        mediaData = items;
        mediaJsonUrl = url;
        currentIndex = 0;
        currMediaJsonDirUrl = "";
        if (url) {
            var parsedUrl = new URL(url);
            if (parsedUrl.protocol === "file:") {
                var path = parsedUrl.pathname;
                currMediaJsonDirUrl = path.substring(0, path.lastIndexOf("/"));
            }
        }
        refreshVideo(true);
        showNotification("媒体数据加载成功", "已加载 " + mediaData.length + " 个媒体文件", "#34d399");
    }

    function readUserJsonUrl(url) {
        if(url === "") {
            latestJsonRequest = Object.assign({}, latestJsonRequest, {user: ""});
            userData = [];
            userJsonUrl = "";
            currUserName = "";
            showNotification("已退出登录", "用户数据已清空", "#6b7280");
            likeIcon.holdHovered = false;
            bookMarkIcon.holdHovered = false;
            starIcon.holdHovered = false;
            likeIcon.refresh()
            bookMarkIcon.refresh()
            starIcon.refresh()
            return;
        }
        beginJsonRead(url, "user", currMediaJsonDirUrl);
    }

    function applyUserJson(url, jsonData, error) {
        var sourceUsers = jsonData ? jsonArrayValues(jsonData.list) : null;
        if (error || !sourceUsers) {
            showNotification("用户数据加载失败", error || "JSON缺少有效的list数组", "#ef4444");
            return;
        }

        var users = sourceUsers.filter(function(user) {
            return user && typeof user === "object" && typeof user.name === "string";
        });
        if (!users.length) {
            showNotification("用户数据为空", "用户配置文件无效", "#f59e0b");
            return;
        }

        for (var user of users) {
            for (var field of ["like", "bookMark", "star", "image"]) {
                if (user[field] && typeof user[field] === "object") {
                    user[field] = jsonArrayValues(user[field]);
                }
            }
        }
        userData = users;
        userJsonUrl = url;
        currUserName = users[0].name;
        showNotification("用户数据加载成功", "已登录用户：" + (currUserName || "未知用户"), "#3b82f6");
        refreshUserActionIcons();
    }

    function refreshUserActionIcons() {
        likeIcon.holdHovered = false;
        bookMarkIcon.holdHovered = false;
        starIcon.holdHovered = false;
        if (userData.length && mediaData.length) {
            var user = userData[0];
            var mediaPath = mediaData[currentIndex].path;
            var mediaPaths = jsonArrayValues(mediaPath);
            var primaryPath = mediaPaths ? mediaPaths[0] : mediaPath;
            var likedPaths = jsonArrayValues(user.like) || [];
            var bookmarkedPaths = jsonArrayValues(user.bookMark) || [];
            var starredPaths = jsonArrayValues(user.star) || [];
            likeIcon.holdHovered = likedPaths.indexOf(primaryPath) !== -1;
            bookMarkIcon.holdHovered = bookmarkedPaths.indexOf(primaryPath) !== -1;
            starIcon.holdHovered = starredPaths.indexOf(primaryPath) !== -1;
        }
        likeIcon.refresh();
        bookMarkIcon.refresh();
        starIcon.refresh();
    }

    function readUserInfoJsonUrl(url) {
        beginJsonRead(url, "userInfo", "");
    }

    function applyUserInfoJson(jsonData, error) {
        var users = jsonData ? jsonArrayValues(jsonData.list) : null;
        if (error || !users || !users.length) {
            showNotification("无法加载用户信息", error || "用户信息文件为空或格式无效", "#ef4444");
            return;
        }
        var user = users.find(function(item) {
            return item && typeof item === "object";
        });
        if (!user) {
            showNotification("无法加载用户信息", "未找到有效的用户记录", "#ef4444");
            return;
        }
        videoView.parent.showUserInfoDialog(user);
    }

    function updateMediaJsonUrl(index, updatedData) {
        if(mediaJsonUrl) {
            var data = updatedData || mediaData[index];
            if (rPlayerDataReader.updateMediaJsonUrl(mediaJsonUrl, data)) {
                if (updatedData) {
                    var updatedMedia = mediaData.slice();
                    updatedMedia[index] = updatedData;
                    mediaData = updatedMedia;
                }
                return true;
            }
            showNotification("保存失败", "请确认数据源是可写的本地JSON文件", "#ef4444");
            return false;
        }
        showNotification("保存失败", "当前媒体数据没有可写入的本地JSON文件", "#ef4444");
        return false;
    }

    function updateUserJsonUrl() {
        if(userJsonUrl) {
            if (userData.length) {
                var saveData = JSON.parse(JSON.stringify(userData[0]));
                for (var key of ["like", "bookMark", "star", "image"]) {
                    if (!Array.isArray(saveData[key])) {
                        continue;
                    }
                    for (var i = 0; i < saveData[key].length; i++) {
                        if (currMediaJsonDirUrl && typeof saveData[key][i] === "string") {
                            saveData[key][i] = saveData[key][i].replace(
                                currMediaJsonDirUrl, "{JSON_PATH}");
                        }
                    }
                }
                if (rPlayerDataReader.updateUserJsonUrl(userJsonUrl, saveData)) {
                    return true;
                }
            }
            showNotification("保存失败", "请确认用户数据源是可写的本地JSON文件", "#ef4444");
            return false;
        }
        return false;
    }

    function updateUserList(item,enable) {
        if (!userData.length) {
            return;
        }
        var oldList = Array.isArray(userData[0][item]) ? userData[0][item].slice() : null;
        if(enable) {
            if (oldList === null) {
                userData[0][item] = [];
            }
            var path = mediaData[currentIndex].path;
            var paths = jsonArrayValues(path);
            var keyPath = paths ? paths[0] : path;
            if (userData[0][item].indexOf(keyPath) === -1) {
                userData[0][item].push(keyPath);
            }
        } else {
            if (oldList === null) {
                return;
            }
            var currentPath = mediaData[currentIndex].path;
            var currentPaths = jsonArrayValues(currentPath);
            var currentKeyPath = currentPaths ? currentPaths[0] : currentPath;
            var index = userData[0][item].indexOf(currentKeyPath);
            if (index !== -1) {
                userData[0][item].splice(index, 1);
            }
        }
        if (!updateUserJsonUrl()) {
            if (oldList === null) {
                delete userData[0][item];
            } else {
                userData[0][item] = oldList;
            }
            refreshUserActionIcons();
        }
    }

    function updateVideoInfo(title,info) {
        if(mediaData.length) {
            var updatedMedia = Object.assign({}, mediaData[currentIndex], {
                info: info,
                title: title
            });
            if (updateMediaJsonUrl(currentIndex, updatedMedia)) {
                videoTitle.text = title;
                videoInfo.text = info;
                showNotification("信息已更新", "视频信息保存成功", "#10b981");
            }
        }
    }

    function updateVideoComment(list) {
        if(mediaData.length) {
            var updatedMedia = Object.assign({}, mediaData[currentIndex], {comment: list});
            if (updateMediaJsonUrl(currentIndex, updatedMedia)) {
                showNotification("评论已更新", "共 " + list.length + " 条评论", "#8b5cf6");
            }
        }
    }

    function refreshVideo(direction) {
        var video = mediaData[currentIndex];
        var imageBgm = undefined;
        if(typeof video.bgm !== "undefined") {
            imageBgm = video.bgm;
        } else if(typeof video.backgroundMusic !== "undefined") {
            imageBgm = video.backgroundMusic;
        } else if(typeof video.music !== "undefined") {
            imageBgm = video.music;
        }
        if(typeof video.type === "undefined") {
            videoPlayer.switchVideo("video",{"path": video.path, "audio": null, "bgm": null},direction);
        } else {
            videoPlayer.switchVideo(video.type,{"path": video.path, "audio": video.audio, "bgm": imageBgm},direction);
        }
        videoTitle.text = video.title;
        videoInfo.text = video.info;
        if(typeof video.icon !== "undefined") {
            videoIcon.source = video.icon;
        } else {
            videoIcon.source = fontIcon ? fontIcon.getIcon("0xf110","Default",videoIcon.radius*2) : ""
        }
        if(typeof video.icon2 !== "undefined") {
            videoIcon2.source = video.icon2;
            videoIcon2.visible = true;
        } else {
            videoIcon2.visible = false;
        }
        if(typeof video.like === "undefined") {
            likeNum.text = Math.floor(Math.random() * (10000 - 1000 + 1)) + 1000;
        } else {
            likeNum.text = video.like;
        }
        if(typeof video.bookMark === "undefined") {
            bookMarkNum.text = Math.floor(Math.random() * (10000 - 1000 + 1)) + 1000;
        } else {
            bookMarkNum.text = video.bookMark;
        }
        if(typeof video.star === "undefined") {
            starNum.text = Math.floor(Math.random() * (10000 - 1000 + 1)) + 1000;
        } else {
            starNum.text = video.star;
        }
        refreshUserActionIcons();
    }

    function moveToVideo(next) {
        if (mediaData.length < 2) {
            videoPlayer.cancelDrag();
            return;
        }
        var startIndex = currentIndex;
        var step = next ? 1 : -1;
        do {
            currentIndex = (currentIndex + step + mediaData.length) % mediaData.length;
            if (currentIndex === startIndex) {
                updateFilteredInfo("");
                updateFilteredTitle("");
                break;
            }
            var video = mediaData[currentIndex];
            if ((filtered_title === "" || video.title === filtered_title)
                    && (filtered_info === "" || video.info.indexOf("#" + filtered_info) !== -1)) {
                break;
            }
        } while (true);
        refreshVideo(next);
    }

    function hideUI(enable){
        var video = mediaData[currentIndex];
        if(typeof video.icon2 !== "undefined") {
            videoIcon2.visible = enable;
        } else {
            videoIcon2.visible = false;
        }
        videoIcon.visible = enable;
        likeIcon.visible = enable;
        bookMarkIcon.visible = enable;
        starIcon.visible = enable;
        contentIcon.visible = enable;
        infoIcon.visible = enable;
        videoTitleLabel.visible = enable;
        videoInfoLabel.visible = enable;
    }

    function updateFilteredTitle(title) {
        if (title !== filtered_title) {
            var notificationMainTitle = title !== "" ? "已进入筛选模式" : "已退出筛选模式";
            var notificationSubTitle = title !== "" ? ("只看作者: " + title) : ("取消只看作者: " + filtered_title);
            var notificationThemeColor = title !== "" ? "#ff69b4" : "#34d399";
            filtered_title = title;
            showNotification(notificationMainTitle, notificationSubTitle, notificationThemeColor);
        }
    }

    function updateFilteredInfo(info) {
        if (info !== filtered_info) {
            var notificationMainTitle = info !== "" ? "已进入筛选模式" : "已退出筛选模式";
            var notificationSubTitle = info !== "" ? ("只看系列: " + info) : ("取消只看系列: " + filtered_info);
            var notificationThemeColor = info !== "" ? "#ff69b4" : "#34d399";
            filtered_info = info;
            showNotification(notificationMainTitle, notificationSubTitle, notificationThemeColor);
        }
    }

    Rectangle {
        id: videoView
        anchors.fill: parent
        anchors.leftMargin: 0
        anchors.topMargin: 0
        color: "black"

        VideoPlayer {
            id: videoPlayer
            objectName: "videoPlayer"
            anchors.fill: parent
            anchors.leftMargin: 0
            anchors.topMargin: 0
            z: 1
            onFullScreened: function(fullScreen) {
                hideUI(!fullScreen);
                videoView.parent.fullScreened(fullScreen);
            }
        }

        Icon {
            id: videoIcon
            y: 1104
            radius: 50
            anchors.left: videoInfoLabel.left
            anchors.bottom: videoInfoLabel.top
            anchors.leftMargin: 0
            anchors.bottomMargin: 20
            z: 1
            enablePressAnimation: false
            hoveredScale: 1.5

            RotationAnimator on rotation {
                from: 0
                to: 360
                duration: 5000
                running: true
                loops: Animation.Infinite
            }

            Rectangle {
                anchors.centerIn: parent
                width: parent.radius * 2 + 12
                height: parent.radius * 2 + 12
                radius: (parent.radius * 2 + 12) / 2
                color: "transparent"
                border.color: filtered_title !== "" ? "#ff69b4" : "transparent"
                border.width: filtered_title !== "" ? 8 : 0
                z: -1
                visible: true
            }

            onClicked: {
                if(mediaData.length) {
                    if(typeof videoIcon.source === "undefined") {
                        showNotification("无法查看详情", "头像信息不可用", "#ef4444");
                        return;
                    }
                    var imgPath = String(videoIcon.source);
                    var jsonPath = imgPath.substring(0, imgPath.lastIndexOf("/")) + "/data.json";
                    readUserInfoJsonUrl(jsonPath);
                }
            }
            onLongPressed: {
                if(mediaData.length) {
                    if(filtered_title !== "") {
                        updateFilteredTitle("");
                    } else {
                        updateFilteredTitle(mediaData[currentIndex].title);
                    }
                }
            }
        }

        Icon {
            id: videoIcon2
            radius: videoIcon.radius
            anchors.left: videoIcon.right
            anchors.bottom: videoIcon.bottom
            anchors.leftMargin: 40
            anchors.bottomMargin: 0
            z: 1
            enablePressAnimation: videoIcon.enablePressAnimation
            hoveredScale: videoIcon.hoveredScale
            visible: false

            RotationAnimator on rotation {
                from: 0
                to: 360
                duration: 5000
                running: true
                loops: Animation.Infinite
            }

            Rectangle {
                anchors.centerIn: parent
                width: parent.radius * 2 + 12
                height: parent.radius * 2 + 12
                radius: (parent.radius * 2 + 12) / 2
                color: "transparent"
                border.color: filtered_title !== "" ? "#ff69b4" : "transparent"
                border.width: filtered_title !== "" ? 8 : 0
                z: -1
                visible: true
            }

            onClicked: {
                if(mediaData.length) {
                    if(typeof videoIcon2.source === "undefined") {
                        showNotification("无法查看详情", "头像信息不可用", "#ef4444");
                        return;
                    }
                    var imgPath = String(videoIcon2.source);
                    var jsonPath = imgPath.substring(0, imgPath.lastIndexOf("/")) + "/data.json";
                    readUserInfoJsonUrl(jsonPath);
                }
            }
            onLongPressed: {
                if(mediaData.length) {
                    if(filtered_title !== "") {
                        updateFilteredTitle("");
                    } else {
                        updateFilteredTitle(mediaData[currentIndex].title);
                    }
                }
            }
        }

        Label {
            id : videoTitleLabel
            Text {
                id: videoTitle
                text: "\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_"
                color: filtered_title !== "" ? "#ff69b4" : "white"
                textFormat: Text.MarkdownText
                font.pixelSize: 60
                style: Text.Outline
                styleColor: "black"
            }
            anchors.left: videoIcon2.visible ? videoIcon2.right : videoIcon.right
            anchors.right: videoInfoLabel.right
            anchors.top: videoIcon2.visible ? videoIcon2.top : videoIcon.top
            anchors.leftMargin: 20
            anchors.rightMargin: 0
            anchors.topMargin: 0
            height: videoIcon.radius*2
            horizontalAlignment: Text.AlignLeft
            verticalAlignment: Text.AlignVCenter
            font.capitalization: Font.Capitalize
            z: 1
        }

        Label {
            id : videoInfoLabel
            Text {
                id: videoInfo
                text: "\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\n\n\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\n\n\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\n\n\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\n\n"
                color: filtered_info !== "" ? "#ff69b4" : "white"
                textFormat: Text.MarkdownText
                font.pixelSize: 40
                font.capitalization: Font.Capitalize
                style: Text.Outline
                styleColor: "black"
                onLinkActivated: (url) => {
                    if(url.startsWith("http://") || url.startsWith("https://")) {
                        Qt.openUrlExternally(url)
                    } else if(url.startsWith("rplayerfilter://")) {
                        var info = url.replace("rplayerfilter://", "")
                        if (info === filtered_info) {
                            updateFilteredInfo("")
                        } else {
                            updateFilteredInfo(info)
                        }
                    }
                }
            }
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.bottom
            anchors.bottom: parent.bottom
            anchors.leftMargin: 20
            anchors.rightMargin: 20
            anchors.topMargin: -320
            anchors.bottomMargin: 50
            horizontalAlignment: Text.AlignLeft
            verticalAlignment: Text.AlignTop
            z: 1
        }

        Icon {
            id: infoIcon
            radius: 50
            anchors.right: videoInfoLabel.right
            anchors.rightMargin: 20
            anchors.bottom: videoInfoLabel.bottom
            anchors.bottomMargin: 50
            z: 1
            codePoint: "0xf007"
            enableHover: true
            hoveredColor: "#1abc9c"
            borderWidth : 0
            Rectangle {
                height: 40
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.bottom
                anchors.leftMargin: 0
                anchors.rightMargin: 0
                anchors.topMargin: 4
                color: "transparent"
                Label {
                    anchors.fill: parent
                    text: "详情"
                    color: "white"
                    font.pixelSize: 40
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    style: Text.Outline
                    styleColor: "black"
                    font.capitalization: Font.Capitalize
                }
            }
            onClicked: {
                if(mediaData.length) {
                    videoView.parent.showInfoDialog(mediaData[currentIndex].title,mediaData[currentIndex].info);
                }
            }
        }

        Icon {
            id: contentIcon
            radius: 50
            anchors.right: infoIcon.right
            anchors.rightMargin: 0
            anchors.bottom: infoIcon.top
            anchors.bottomMargin: 50
            z: 1
            codePoint: "0xf27b"
            enableHover: true
            hoveredColor: "#e066ea"
            borderWidth : 0
            Rectangle {
                height: 40
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.bottom
                anchors.leftMargin: 0
                anchors.rightMargin: 0
                anchors.topMargin: 4
                color: "transparent"
                Label {
                    anchors.fill: parent
                    text: "评论"
                    color: "white"
                    font.pixelSize: 40
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    style: Text.Outline
                    styleColor: "black"
                    font.capitalization: Font.Capitalize
                }
            }
            onClicked: {
                if(mediaData.length) {
                    videoView.parent.showCommentDialog(mediaData[currentIndex].comment);
                }
            }
        }

        Icon {
            id: likeIcon
            radius: 50
            anchors.right: infoIcon.right
            anchors.rightMargin: 0
            anchors.bottom: contentIcon.top
            anchors.bottomMargin: 50
            z: 1
            codePoint: "0xf004"
            enableHover: true
            hoveredColor: "#e74c3c"
            borderWidth : 0
            Rectangle {
                height: 40
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.bottom
                anchors.leftMargin: 0
                anchors.rightMargin: 0
                anchors.topMargin: 4
                color: "transparent"
                Label {
                    id: likeNum
                    anchors.fill: parent
                    text: "0"
                    color: "white"
                    font.pixelSize: 40
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    style: Text.Outline
                    styleColor: "black"
                    font.capitalization: Font.Capitalize
                }
            }
            onClicked: {
                if(mediaData.length) {
                    var curr = parseInt(likeNum.text);
                    var next = curr + (holdHovered ? -1 : 1);
                    var updatedMedia = Object.assign({}, mediaData[currentIndex], {like: next});
                    if (updateMediaJsonUrl(currentIndex, updatedMedia)) {
                        likeNum.text = next;
                        holdHovered = !holdHovered;
                        showNotification(holdHovered ? "点赞成功" : "取消点赞",
                                         "点赞数：" + next, holdHovered ? "#e74c3c" : "#6b7280");
                        updateUserList("like", holdHovered);
                    }
                }
            }
        }

        Icon {
            id: bookMarkIcon
            radius: 50
            anchors.right: infoIcon.right
            anchors.rightMargin: 0
            anchors.bottom: likeIcon.top
            anchors.bottomMargin: 50
            z: 1
            codePoint: "0xf006"
            enableHover: true
            hoveredColor: "#3498db"
            borderWidth : 0
            Rectangle {
                height: 40
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.bottom
                anchors.leftMargin: 0
                anchors.rightMargin: 0
                anchors.topMargin: 4
                color: "transparent"
                Label {
                    id: bookMarkNum
                    anchors.fill: parent
                    text: "0"
                    color: "white"
                    font.pixelSize: 40
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    style: Text.Outline
                    styleColor: "black"
                    font.capitalization: Font.Capitalize
                }
            }
            onClicked: {
                if(mediaData.length) {
                    var curr = parseInt(bookMarkNum.text);
                    var next = curr + (holdHovered ? -1 : 1);
                    var updatedMedia = Object.assign({}, mediaData[currentIndex], {bookMark: next});
                    if (updateMediaJsonUrl(currentIndex, updatedMedia)) {
                        bookMarkNum.text = next;
                        holdHovered = !holdHovered;
                        showNotification(holdHovered ? "收藏成功" : "取消收藏",
                                         "收藏数：" + next, holdHovered ? "#3498db" : "#6b7280");
                        updateUserList("bookMark", holdHovered);
                    }
                }
            }
        }

        Icon {
            id: starIcon
            radius: 50
            anchors.right: infoIcon.right
            anchors.rightMargin: 0
            anchors.bottom: bookMarkIcon.top
            anchors.bottomMargin: 50
            z: 1
            codePoint: "0xf087"
            enableHover: true
            hoveredColor: "#f1c40f"
            borderWidth : 0
            Rectangle {
                height: 40
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.bottom
                anchors.leftMargin: 0
                anchors.rightMargin: 0
                anchors.topMargin: 4
                color: "transparent"
                Label {
                    id: starNum
                    anchors.fill: parent
                    text: "0"
                    color: "white"
                    font.pixelSize: 40
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    style: Text.Outline
                    styleColor: "black"
                    font.capitalization: Font.Capitalize
                }
            }
            onClicked: {
                if(mediaData.length) {
                    var curr = parseInt(starNum.text);
                    var next = curr + (holdHovered ? -1 : 1);
                    var updatedMedia = Object.assign({}, mediaData[currentIndex], {star: next});
                    if (updateMediaJsonUrl(currentIndex, updatedMedia)) {
                        starNum.text = next;
                        holdHovered = !holdHovered;
                        showNotification(holdHovered ? "星标成功" : "取消星标",
                                         "星标数：" + next, holdHovered ? "#f1c40f" : "#6b7280");
                        updateUserList("star", holdHovered);
                    }
                }
            }
        }

        MultiPointTouchArea {
            id: multiPointTouchArea
            anchors.fill: parent
            anchors.leftMargin: 0
            anchors.topMargin: 0
            
            property bool isLongPress: false
            property bool gestureCanceled: false
            property bool gestureActive: false
            property string axis: ""
            property real sampleX: 0
            property real sampleY: 0
            property double sampleTime: 0
            property real velocityX: 0
            property real velocityY: 0
            readonly property real touchSlop: Math.max(12, Math.min(chickThreshold, height * 0.02))
            
            Timer {
                id: longPressTimer
                interval: 800  // 800ms for long press detection
                running: false
                onTriggered: {
                    multiPointTouchArea.isLongPress = true;
                    if(mediaData.length) {
                        videoPlayer.togglePlaybackSpeed();
                        showNotification("已切换播放速度", "当前播放速度: X" + videoPlayer.playbackRate, "#ffffffff");
                    }
                }
            }
            
            onPressed: function(touchPoints) {
                if (touchPoints.length !== 1 || gestureActive || gestureCanceled || videoPlayer.gestureBusy) {
                    gestureCanceled = true;
                    longPressTimer.stop();
                    videoPlayer.cancelDrag();
                    return;
                }
                gestureActive = true;
                isLongPress = false;
                axis = "";
                velocityX = 0;
                velocityY = 0;
                sampleX = touchPoints[0].x;
                sampleY = touchPoints[0].y;
                sampleTime = Date.now();
                longPressTimer.start();
            }

            onUpdated: function(touchPoints) {
                if (gestureCanceled || isLongPress || touchPoints.length !== 1 || !mediaData.length) {
                    return;
                }
                var point = touchPoints[0];
                var dx = point.x - point.startX;
                var dy = point.y - point.startY;
                if (Math.max(Math.abs(dx), Math.abs(dy)) > touchSlop) {
                    longPressTimer.stop();
                    if (axis === "") {
                        axis = Math.abs(dy) > Math.abs(dx) ? "vertical" : "horizontal";
                    }
                }
                if (axis === "vertical" && !videoPlayer.fullScreen && !videoPlayer.paused) {
                    videoPlayer.dragVideo(dy);
                } else if (axis === "horizontal" && !videoPlayer.fullScreen && !videoPlayer.paused) {
                    videoPlayer.dragImage(dx);
                }
                if (axis !== "") {
                    var now = Date.now();
                    if (now - sampleTime >= 30) {
                        velocityX = (point.x - sampleX) / (now - sampleTime);
                        velocityY = (point.y - sampleY) / (now - sampleTime);
                        sampleX = point.x;
                        sampleY = point.y;
                        sampleTime = now;
                    }
                }
            }

            onReleased: function(touchPoints) {
                longPressTimer.stop();
                if (!gestureCanceled && touchPoints.length === 1 && !isLongPress) {
                    var touchPoint = touchPoints[0];
                    if(mediaData.length) {
                        var dx = touchPoint.x - touchPoint.startX;
                        var dy = touchPoint.y - touchPoint.startY;
                        if (axis === "" && Math.max(Math.abs(dx), Math.abs(dy)) < touchSlop) {
                            videoPlayer.pause();
                        } else if (videoPlayer.fullScreen) {
                            if (axis === "horizontal" && dx < -slideThreshold) {
                                videoPlayer.exitFullScreen();
                                showNotification("退出全屏", "已退出全屏模式", "#10b981");
                            }
                        } else if (!videoPlayer.paused) {
                            if (axis === "vertical") {
                                var elapsed = Date.now() - sampleTime;
                                var recentVelocity = elapsed < 100 ? velocityY : 0;
                                if (elapsed > 0 && elapsed < 100 && touchPoint.y !== sampleY) {
                                    recentVelocity = (touchPoint.y - sampleY) / elapsed;
                                }
                                var fastFlick = Math.abs(dy) > touchSlop * 2
                                    && Math.abs(recentVelocity) > 0.8 && dy * recentVelocity > 0;
                                if (Math.abs(dy) >= Math.min(slideThreshold, height * 0.15) || fastFlick) {
                                    moveToVideo(dy < 0);
                                } else {
                                    videoPlayer.cancelDrag();
                                }
                            } else if (axis === "horizontal") {
                                var horizontalElapsed = Date.now() - sampleTime;
                                var horizontalVelocity = horizontalElapsed < 100 ? velocityX : 0;
                                if (horizontalElapsed > 0 && horizontalElapsed < 100
                                        && touchPoint.x !== sampleX) {
                                    horizontalVelocity = (touchPoint.x - sampleX) / horizontalElapsed;
                                }
                                var horizontalFlick = Math.abs(dx) > touchSlop * 2
                                    && Math.abs(horizontalVelocity) > 0.8 && dx * horizontalVelocity > 0;
                                if (Math.abs(dx) >= Math.min(slideThreshold, width * 0.15) || horizontalFlick) {
                                    videoPlayer.switchImage(dx < 0);
                                } else {
                                    videoPlayer.cancelDrag();
                                }
                            }
                        }
                    }
                }
                if (gestureCanceled || isLongPress) {
                    videoPlayer.cancelDrag();
                }
                gestureCanceled = false;
                gestureActive = false;
                axis = "";
            }

            onCanceled: function(touchPoints) {
                longPressTimer.stop();
                gestureCanceled = false;
                gestureActive = false;
                axis = "";
                videoPlayer.cancelDrag();
            }
        }

        // notification
        Rectangle {
            property string mainTitle: "mainTitle"
            property string subTitle: "subTitle"
            property string themeColor: "#ff69b4"

            id: notification
            anchors.centerIn: parent
            width: Math.min(parent.width * 0.8, 600)
            height: 120
            radius: 20
            color: "#80000000"
            border.color: themeColor
            border.width: 3
            opacity: 0.0
            z: 10
            
            Rectangle {
                anchors.fill: parent
                anchors.margins: 3
                radius: parent.radius - 3
                color: "transparent"
                border.color: notification.themeColor
                border.width: 1
                opacity: 0.5
            }
            
            Column {
                anchors.centerIn: parent
                spacing: 10
                
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: notification.mainTitle
                    color: notification.themeColor
                    font.pixelSize: 36
                    font.bold: true
                    style: Text.Outline
                    styleColor: "black"
                }
                
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: notification.subTitle
                    color: "white"
                    font.pixelSize: 24
                    style: Text.Outline
                    styleColor: "black"
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                }
            }
            
            // Fade in animation
            Behavior on opacity {
                PropertyAnimation {
                    duration: 300
                    easing.type: Easing.InOutQuad
                }
            }
            
            // Auto hide timer
            Timer {
                id: notificationTimer
                interval: 3000
                running: false
                onTriggered: {
                    fadeOutAnimation.start()
                }
            }
            
            // Fade out animation for auto-hide
            PropertyAnimation {
                id: fadeOutAnimation
                target: notification
                property: "opacity"
                from: 1.0
                to: 0.0
                duration: 500
                easing.type: Easing.InOutQuad
            }
        }
    }
}
