#ifndef RPLAYERDATAREADER_H
#define RPLAYERDATAREADER_H

#include <QObject>
#include <QFile>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonParseError>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QSaveFile>
#include <QStandardPaths>
#include <QTimer>
#include <QUrl>
#include <QDebug>

class RPlayerDataReader : public QObject {
    Q_OBJECT
public:
    explicit RPlayerDataReader(QObject *parent = nullptr) : QObject(parent) {}

    Q_INVOKABLE void loadJsonUrl(const QString &filePath, const QString &requestId,
                                 const QString &jsonPath = QString()) {
        QJsonParseError parseError;
        const QJsonDocument inlineDocument = QJsonDocument::fromJson(filePath.toUtf8(), &parseError);
        if (parseError.error == QJsonParseError::NoError && inlineDocument.isObject()) {
            emit jsonReadFinished(requestId, inlineDocument.object().toVariantMap(), QString());
            return;
        }

        const QUrl url(filePath);
        if (url.isLocalFile()) {
            QFile file(url.toLocalFile());
            if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) {
                emit jsonReadFinished(requestId, {}, file.errorString());
                return;
            }

            QByteArray jsonData = file.readAll();
            const QString basePath = jsonPath.isEmpty()
                ? QFileInfo(file).absolutePath()
                : jsonPath;
            jsonData.replace("{JSON_PATH}", basePath.toUtf8());
            emitParsedJson(requestId, jsonData, filePath);
            return;
        }

        if (!url.isValid() || (url.scheme() != "http" && url.scheme() != "https")) {
            emit jsonReadFinished(requestId, {}, QStringLiteral("Unsupported or invalid URL"));
            return;
        }

        QNetworkRequest request(url);
        QNetworkReply *reply = m_networkAccessManager.get(request);
        connect(reply, &QNetworkReply::finished, this, [this, reply, requestId, filePath]() {
            if (reply->error() != QNetworkReply::NoError) {
                emit jsonReadFinished(requestId, {}, reply->errorString());
            } else {
                emitParsedJson(requestId, reply->readAll(), filePath);
            }
            reply->deleteLater();
        });
        QTimer::singleShot(30000, reply, [reply]() {
            if (reply->isRunning()) {
                reply->abort();
            }
        });
    }

    Q_INVOKABLE bool updateMediaJsonUrl(const QString &filePath, const QVariantMap &data) {
        const QUrl url(filePath);
        if (!url.isLocalFile()) {
            qWarning() << "Cannot update non-local media JSON:" << filePath;
            return false;
        }

        QFile file(url.toLocalFile());
        if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) {
            qWarning() << "Failed to open file:" << filePath << file.errorString();
            return false;
        }
        const QByteArray jsonData = file.readAll();
        file.close();

        QJsonParseError parseError;
        QJsonDocument document = QJsonDocument::fromJson(jsonData, &parseError);
        if (parseError.error != QJsonParseError::NoError || !document.isObject()) {
            qWarning() << "Failed to parse local JSON file:" << filePath << parseError.errorString();
            return false;
        }

        QJsonObject root = document.object();
        QJsonArray list = root.value("list").toArray();
        QJsonObject updateObject = QJsonObject::fromVariantMap(data);
        const QString basePath = QFileInfo(url.toLocalFile()).absolutePath();
        bool found = false;
        for (qsizetype i = 0; i < list.size(); ++i) {
            const QJsonObject item = list[i].toObject();
            if (!mediaPathsMatch(item.value("path"), updateObject.value("path"), basePath)) {
                continue;
            }

            found = true;
            if (updateObject.value("info").toString().isEmpty()) {
                list.removeAt(i);
            } else {
                if (item.value("icon").isString() && updateObject.value("icon").isString()) {
                    updateObject["icon"] = item.value("icon");
                }
                updateObject["path"] = item.value("path");
                list[i] = updateObject;
            }
            break;
        }

        if (!found) {
            qWarning() << "Media entry was not found in:" << filePath;
            return false;
        }

        root["list"] = list;
        return saveJsonFile(url.toLocalFile(), QJsonDocument(root).toJson());
    }

    Q_INVOKABLE bool updateUserJsonUrl(const QString &filePath, const QVariantMap &data) {
        const QUrl url(filePath);
        if (!url.isLocalFile()) {
            qWarning() << "Cannot update non-local user JSON:" << filePath;
            return false;
        }

        QFile file(url.toLocalFile());
        if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) {
            qWarning() << "Failed to open file:" << filePath << file.errorString();
            return false;
        }
        const QByteArray jsonData = file.readAll();
        file.close();

        QJsonParseError parseError;
        QJsonDocument document = QJsonDocument::fromJson(jsonData, &parseError);
        if (parseError.error != QJsonParseError::NoError || !document.isObject()) {
            qWarning() << "Failed to parse local JSON file:" << filePath << parseError.errorString();
            return false;
        }

        QJsonObject root = document.object();
        QJsonArray list = root.value("list").toArray();
        const QJsonObject updateObject = QJsonObject::fromVariantMap(data);
        bool found = false;
        for (qsizetype i = 0; i < list.size(); ++i) {
            const QJsonObject item = list[i].toObject();
            if (item.value("name").isString()
                && item.value("name") == updateObject.value("name")) {
                list[i] = updateObject;
                found = true;
                break;
            }
        }
        if (!found) {
            qWarning() << "User entry was not found in:" << filePath;
            return false;
        }

        root["list"] = list;
        return saveJsonFile(url.toLocalFile(), QJsonDocument(root).toJson());
    }

    Q_INVOKABLE QString getDocumentsPath() {
        return QStandardPaths::writableLocation(QStandardPaths::DocumentsLocation);
    }

signals:
    void jsonReadFinished(const QString &requestId, const QVariantMap &data, const QString &error);

private:
    static QVariantMap parseJsonObject(const QByteArray &jsonData, const QString &source,
                                       QString *error) {
        QJsonParseError parseError;
        const QJsonDocument document = QJsonDocument::fromJson(jsonData, &parseError);
        if (parseError.error != QJsonParseError::NoError || !document.isObject()) {
            *error = QStringLiteral("Invalid JSON in %1: %2")
                         .arg(source, parseError.errorString());
            return {};
        }
        return document.object().toVariantMap();
    }

    void emitParsedJson(const QString &requestId, const QByteArray &jsonData,
                        const QString &source) {
        QString error;
        const QVariantMap data = parseJsonObject(jsonData, source, &error);
        if (!error.isEmpty()) {
            qWarning() << error;
        }
        emit jsonReadFinished(requestId, data, error);
    }

    static QString expandJsonPath(QString path, const QString &basePath) {
        path.replace("{JSON_PATH}", basePath);
        return path;
    }

    static bool mediaPathsMatch(const QJsonValue &stored, const QJsonValue &updated,
                                const QString &basePath) {
        if (stored.isString() && updated.isString()) {
            return expandJsonPath(stored.toString(), basePath) == updated.toString();
        }
        if (!stored.isArray() || !updated.isArray()) {
            return false;
        }

        const QJsonArray storedPaths = stored.toArray();
        const QJsonArray updatedPaths = updated.toArray();
        if (storedPaths.size() != updatedPaths.size()) {
            return false;
        }
        for (qsizetype i = 0; i < storedPaths.size(); ++i) {
            if (!storedPaths[i].isString() || !updatedPaths[i].isString()
                || expandJsonPath(storedPaths[i].toString(), basePath) != updatedPaths[i].toString()) {
                return false;
            }
        }
        return true;
    }

    static bool saveJsonFile(const QString &filePath, const QByteArray &jsonData) {
        QSaveFile file(filePath);
        if (!file.open(QIODevice::WriteOnly | QIODevice::Text)) {
            qWarning() << "Failed to open file for writing:" << filePath << file.errorString();
            return false;
        }
        if (file.write(jsonData) != jsonData.size()) {
            qWarning() << "Failed to write JSON file:" << filePath << file.errorString();
            file.cancelWriting();
            return false;
        }
        if (!file.commit()) {
            qWarning() << "Failed to commit JSON file:" << filePath << file.errorString();
            return false;
        }
        return true;
    }

    QNetworkAccessManager m_networkAccessManager;
};

#endif // RPLAYERDATAREADER_H
