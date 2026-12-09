#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QSignalSpy>
#include <QTemporaryDir>
#include <QTest>
#include <QUrl>

#include "rplayerdatareader.h"

class RPlayerDataReaderTests : public QObject {
    Q_OBJECT

private:
    static bool writeFile(const QString &path, const QByteArray &contents) {
        QFile file(path);
        return file.open(QIODevice::WriteOnly | QIODevice::Text)
            && file.write(contents) == contents.size();
    }

    static QJsonObject readJsonObject(const QString &path) {
        QFile file(path);
        if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) {
            return {};
        }
        return QJsonDocument::fromJson(file.readAll()).object();
    }

private slots:
    void loadInlineJson() {
        RPlayerDataReader reader;
        QSignalSpy spy(&reader, &RPlayerDataReader::jsonReadFinished);
        QVERIFY(spy.isValid());

        reader.loadJsonUrl(QStringLiteral("{\"list\":[{\"title\":\"one\"}]}"), "inline");

        QCOMPARE(spy.count(), 1);
        const QList<QVariant> arguments = spy.takeFirst();
        QCOMPARE(arguments.at(0).toString(), QStringLiteral("inline"));
        QCOMPARE(arguments.at(1).toMap().value("list").toList().size(), 1);
        QVERIFY(arguments.at(2).toString().isEmpty());
    }

    void loadLocalJsonExpandsBasePath() {
        QTemporaryDir directory;
        QVERIFY(directory.isValid());
        const QString path = directory.filePath("media.json");
        const QByteArray contents =
            R"JSON({"list":[{"path":"file://{JSON_PATH}/one.mp4"}]})JSON";
        QVERIFY(writeFile(path, contents));

        RPlayerDataReader reader;
        QSignalSpy spy(&reader, &RPlayerDataReader::jsonReadFinished);
        QVERIFY(spy.isValid());

        reader.loadJsonUrl(QUrl::fromLocalFile(path).toString(), "local");

        QCOMPARE(spy.count(), 1);
        const QVariantMap root = spy.takeFirst().at(1).toMap();
        const QVariantMap media = root.value("list").toList().first().toMap();
        QCOMPARE(media.value("path").toString(),
                 QStringLiteral("file://%1/one.mp4").arg(directory.path()));
    }

    void malformedLocalJsonReportsError() {
        QTemporaryDir directory;
        QVERIFY(directory.isValid());
        const QString path = directory.filePath("invalid.json");
        QVERIFY(writeFile(path, "{not json"));

        RPlayerDataReader reader;
        QSignalSpy spy(&reader, &RPlayerDataReader::jsonReadFinished);
        QVERIFY(spy.isValid());

        reader.loadJsonUrl(QUrl::fromLocalFile(path).toString(), "invalid");

        QCOMPARE(spy.count(), 1);
        const QList<QVariant> arguments = spy.takeFirst();
        QVERIFY(arguments.at(1).toMap().isEmpty());
        QVERIFY(!arguments.at(2).toString().isEmpty());
    }

    void unsupportedUrlReportsError() {
        RPlayerDataReader reader;
        QSignalSpy spy(&reader, &RPlayerDataReader::jsonReadFinished);
        QVERIFY(spy.isValid());

        reader.loadJsonUrl("ftp://example.invalid/media.json", "unsupported");

        QCOMPARE(spy.count(), 1);
        QVERIFY(!spy.takeFirst().at(2).toString().isEmpty());
    }

    void updateMediaPreservesSingleArrayPathEntry() {
        QTemporaryDir directory;
        QVERIFY(directory.isValid());
        const QString path = directory.filePath("media.json");
        const QByteArray original = R"({"list":[{"type":"image","path":["file://{JSON_PATH}/one.jpg","file://{JSON_PATH}/two.jpg"],"icon":"file://{JSON_PATH}/icon.png","title":"old","info":"old"}]})";
        QVERIFY(writeFile(path, original));

        const QString base = directory.path();
        QJsonObject updateObject;
        updateObject["type"] = "image";
        updateObject["path"] = QJsonArray{
            QStringLiteral("file://%1/one.jpg").arg(base),
            QStringLiteral("file://%1/two.jpg").arg(base)
        };
        updateObject["title"] = "updated";
        updateObject["info"] = "updated info";

        RPlayerDataReader reader;
        QVERIFY(reader.updateMediaJsonUrl(
            QUrl::fromLocalFile(path).toString(), updateObject.toVariantMap()));

        const QJsonArray list = readJsonObject(path).value("list").toArray();
        QCOMPARE(list.size(), 1);
        const QJsonObject media = list.first().toObject();
        QCOMPARE(media.value("title").toString(), QStringLiteral("updated"));
        QCOMPARE(media.value("icon").toString(), QStringLiteral("file://{JSON_PATH}/icon.png"));
        QCOMPARE(media.value("path").toArray().size(), 2);
        QCOMPARE(media.value("path").toArray().first().toString(),
                 QStringLiteral("file://{JSON_PATH}/one.jpg"));
    }

    void updateUserPreservesArrayFields() {
        QTemporaryDir directory;
        QVERIFY(directory.isValid());
        const QString path = directory.filePath("user.json");
        const QByteArray contents =
            R"JSON({"list":[{"name":"tester","like":["old"],"star":[]}]})JSON";
        QVERIFY(writeFile(path, contents));

        QVariantMap updatedUser;
        updatedUser.insert("name", "tester");
        updatedUser.insert("like", QStringList{"old", "new"});
        updatedUser.insert("star", QStringList{"starred"});

        RPlayerDataReader reader;
        QVERIFY(reader.updateUserJsonUrl(
            QUrl::fromLocalFile(path).toString(), updatedUser));

        const QJsonObject user = readJsonObject(path).value("list").toArray().first().toObject();
        QCOMPARE(user.value("like").toArray().size(), 2);
        QCOMPARE(user.value("like").toArray().last().toString(), QStringLiteral("new"));
        QCOMPARE(user.value("star").toArray().first().toString(), QStringLiteral("starred"));
    }

    void rejectRemoteJsonWrites() {
        RPlayerDataReader reader;
        QVERIFY(!reader.updateMediaJsonUrl("https://example.invalid/media.json", {}));
        QVERIFY(!reader.updateUserJsonUrl("https://example.invalid/user.json", {}));
    }
};

QTEST_GUILESS_MAIN(RPlayerDataReaderTests)

#include "tst_rplayerdatareader.moc"
