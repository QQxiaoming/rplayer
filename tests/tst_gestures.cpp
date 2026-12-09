#include <QImage>
#include <QQmlContext>
#include <QQuickItem>
#include <QQuickView>
#include <QTemporaryDir>
#include <QTest>
#include <QUrl>

#include "rplayerdatareader.h"

class GestureTests : public QObject {
    Q_OBJECT

private:
    QTemporaryDir directory;
    RPlayerDataReader reader;
    QQuickView view;
    QObject *player = nullptr;
    QPointingDevice *touchDevice = nullptr;

    void loadMedia(int count, int imageCount = 1) {
        QVariantList items;
        QStringList paths;
        for (int i = 0; i < imageCount; ++i) {
            paths.append(QUrl::fromLocalFile(directory.filePath(QString("image%1.png").arg(i))).toString());
        }
        for (int i = 0; i < count; ++i) {
            items.append(QVariantMap{
                {"type", "image"}, {"path", paths},
                {"title", QString::number(i)}, {"info", "test"}
            });
        }
        const QVariantMap data{{"list", items}};
        QVERIFY(QMetaObject::invokeMethod(view.rootObject(), "applyMediaJson",
                                         Q_ARG(QVariant, QString()),
                                         Q_ARG(QVariant, data),
                                         Q_ARG(QVariant, QString())));
        QTRY_COMPARE_WITH_TIMEOUT(view.rootObject()->property("mediaData").toList().size(),
                                  count, 1000);
        QTRY_VERIFY_WITH_TIMEOUT(!player->property("gestureBusy").toBool(), 2000);
    }

    void drag(const QPoint &start, const QPoint &end) {
        QTest::mousePress(&view, Qt::LeftButton, Qt::NoModifier, start);
        QTest::mouseMove(&view, end, 100);
        QCoreApplication::processEvents();
    }

private slots:
    void initTestCase() {
        QVERIFY(directory.isValid());
        QImage image(20, 20, QImage::Format_RGB32);
        for (int i = 0; i < 3; ++i) {
            image.fill(i == 0 ? Qt::red : i == 1 ? Qt::blue : Qt::green);
            QVERIFY(image.save(directory.filePath(QString("image%1.png").arg(i))));
        }
        view.rootContext()->setContextProperty("rPlayerDataReader", &reader);
        view.rootContext()->setContextProperty("fontIcon", static_cast<QObject *>(nullptr));
        view.setResizeMode(QQuickView::SizeRootObjectToView);
        view.resize(1080, 1920);
        view.setSource(QUrl::fromLocalFile(QStringLiteral(RPLAYER_QML_DIR "/VideoView.qml")));
        QCOMPARE(view.status(), QQuickView::Ready);
        view.show();
        QVERIFY(QTest::qWaitForWindowExposed(&view));
        player = view.rootObject()->findChild<QObject *>("videoPlayer");
        QVERIFY(player);
        touchDevice = QTest::createTouchDevice();
        QVERIFY(touchDevice);
    }

    void dragFollowsAndRebounds() {
        loadMedia(2);
        const int initial = view.rootObject()->property("currentIndex").toInt();
        const QPoint start(300, 500);
        const QPoint end(300, 445);
        drag(start, end);
        QTRY_COMPARE_WITH_TIMEOUT(player->property("gestureOffset").toReal(), -55.0, 1000);
        QTest::mouseRelease(&view, Qt::LeftButton, Qt::NoModifier, end);
        QTRY_COMPARE_WITH_TIMEOUT(player->property("gestureOffset").toReal(), 0.0, 1000);
        QCOMPARE(view.rootObject()->property("currentIndex").toInt(), initial);
    }

    void verticalSwipeChangesAndReturns() {
        loadMedia(2);
        const int initial = view.rootObject()->property("currentIndex").toInt();
        const QPoint start(300, 600);
        const QPoint up(300, 400);
        drag(start, up);
        QTRY_COMPARE_WITH_TIMEOUT(player->property("gestureOffset").toReal(), -200.0, 1000);
        QTest::mouseRelease(&view, Qt::LeftButton, Qt::NoModifier, up);
        QTRY_VERIFY_WITH_TIMEOUT(view.rootObject()->property("currentIndex").toInt() != initial, 1000);
        QTRY_VERIFY_WITH_TIMEOUT(!player->property("gestureBusy").toBool(), 2000);

        const QPoint down(300, 800);
        drag(start, down);
        QTest::mouseRelease(&view, Qt::LeftButton, Qt::NoModifier, down);
        QTRY_COMPARE_WITH_TIMEOUT(view.rootObject()->property("currentIndex").toInt(), initial, 1000);
        QTRY_VERIFY_WITH_TIMEOUT(!player->property("gestureBusy").toBool(), 2000);
    }

    void singleMediaSwipesRebound() {
        loadMedia(1);
        const QPoint start(300, 600);
        const QPoint end(300, 400);
        drag(start, end);
        QTRY_COMPARE_WITH_TIMEOUT(player->property("gestureOffset").toReal(), -200.0, 1000);
        QTest::mouseRelease(&view, Qt::LeftButton, Qt::NoModifier, end);
        QTRY_COMPARE_WITH_TIMEOUT(player->property("gestureOffset").toReal(), 0.0, 1000);
        QCOMPARE(view.rootObject()->property("currentIndex").toInt(), 0);
    }

    void touchDragMovesAndChangesMedia() {
        loadMedia(2);
        const int initial = view.rootObject()->property("currentIndex").toInt();
        const QPoint start(300, 600);
        const QPoint end(300, 400);
        QTest::touchEvent(&view, touchDevice).press(0, start, &view);
        QTest::qWait(50);
        QTest::touchEvent(&view, touchDevice).move(0, end, &view);
        QTRY_COMPARE_WITH_TIMEOUT(player->property("gestureOffset").toReal(), -200.0, 1000);
        QTest::touchEvent(&view, touchDevice).release(0, end, &view);
        QTRY_VERIFY_WITH_TIMEOUT(view.rootObject()->property("currentIndex").toInt() != initial, 1000);
        QTRY_VERIFY_WITH_TIMEOUT(!player->property("gestureBusy").toBool(), 2000);
    }

    void movementCancelsLongPress() {
        loadMedia(2);
        const QPoint start(300, 600);
        const QPoint end(300, 550);
        QTest::mousePress(&view, Qt::LeftButton, Qt::NoModifier, start);
        QTest::mouseMove(&view, end, 100);
        QTRY_COMPARE_WITH_TIMEOUT(player->property("gestureOffset").toReal(), -50.0, 1000);
        QTest::qWait(900);
        QCOMPARE(player->property("playbackRate").toReal(), 1.0);
        QTest::mouseRelease(&view, Qt::LeftButton, Qt::NoModifier, end);
        QTRY_COMPARE_WITH_TIMEOUT(player->property("gestureOffset").toReal(), 0.0, 1000);
    }

    void horizontalDragDoesNotChangeMedia() {
        loadMedia(2);
        const int initial = view.rootObject()->property("currentIndex").toInt();
        const QPoint start(300, 600);
        const QPoint end(500, 650);
        drag(start, end);
        QCOMPARE(player->property("gestureOffset").toReal(), 0.0);
        QTest::mouseRelease(&view, Qt::LeftButton, Qt::NoModifier, end);
        QCOMPARE(view.rootObject()->property("currentIndex").toInt(), initial);
    }

    void fastShortFlickChangesMedia() {
        loadMedia(2);
        const int initial = view.rootObject()->property("currentIndex").toInt();
        const QPoint start(300, 600);
        const QPoint end(300, 520);
        QTest::mousePress(&view, Qt::LeftButton, Qt::NoModifier, start);
        QTest::qWait(35);
        QTest::mouseMove(&view, end);
        QTest::mouseRelease(&view, Qt::LeftButton, Qt::NoModifier, end);
        QTRY_VERIFY_WITH_TIMEOUT(view.rootObject()->property("currentIndex").toInt() != initial, 1000);
        QTRY_VERIFY_WITH_TIMEOUT(!player->property("gestureBusy").toBool(), 2000);
    }

    void secondTouchCancelsDrag() {
        loadMedia(2);
        const int initial = view.rootObject()->property("currentIndex").toInt();
        const QPoint start(300, 600);
        const QPoint end(300, 400);
        const QPoint second(500, 600);
        QTest::touchEvent(&view, touchDevice).press(0, start, &view);
        QTest::touchEvent(&view, touchDevice).move(0, end, &view);
        QTRY_COMPARE_WITH_TIMEOUT(player->property("gestureOffset").toReal(), -200.0, 1000);
        QTest::touchEvent(&view, touchDevice).stationary(0).press(1, second, &view);
        QTRY_COMPARE_WITH_TIMEOUT(player->property("gestureOffset").toReal(), 0.0, 1000);
        QTest::touchEvent(&view, touchDevice).release(0, end, &view).release(1, second, &view);
        QCOMPARE(view.rootObject()->property("currentIndex").toInt(), initial);
    }

    void tapPausesAndResumesImageWithoutAudio() {
        loadMedia(1);
        const QPoint point(300, 600);
        QTest::mouseClick(&view, Qt::LeftButton, Qt::NoModifier, point);
        QTRY_VERIFY(player->property("paused").toBool());
        QTest::mouseClick(&view, Qt::LeftButton, Qt::NoModifier, point);
        QTRY_VERIFY(!player->property("paused").toBool());
    }

    void imageDragFollowsAndSwitchesBothWays() {
        loadMedia(1, 3);
        QObject *gallery = player->property("currentImageView").value<QObject *>();
        QVERIFY(gallery);
        QObject *current = gallery->findChild<QObject *>("currentImage");
        QObject *next = gallery->findChild<QObject *>("nextImage");
        QVERIFY(current);
        QVERIFY(next);
        QCOMPARE(gallery->property("index").toInt(), 0);

        const QPoint start(500, 600);
        const QPoint left(300, 600);
        drag(start, left);
        QTRY_COMPARE_WITH_TIMEOUT(gallery->property("dragOffset").toReal(), -200.0, 1000);
        QCOMPARE(current->property("x").toReal(), -200.0);
        QCOMPARE(next->property("x").toReal(), 880.0);
        QCOMPARE(next->property("source").toUrl(),
                 QUrl::fromLocalFile(directory.filePath("image1.png")));
        QTest::mouseRelease(&view, Qt::LeftButton, Qt::NoModifier, left);
        QTRY_COMPARE_WITH_TIMEOUT(gallery->property("index").toInt(), 1, 1000);
        QCOMPARE(gallery->property("dragOffset").toReal(), 0.0);

        const QPoint right(700, 600);
        drag(start, right);
        QTRY_COMPARE_WITH_TIMEOUT(gallery->property("dragOffset").toReal(), 200.0, 1000);
        QTest::mouseRelease(&view, Qt::LeftButton, Qt::NoModifier, right);
        QTRY_COMPARE_WITH_TIMEOUT(gallery->property("index").toInt(), 0, 1000);
        QCOMPARE(gallery->property("dragOffset").toReal(), 0.0);
    }

    void imageShortDragReboundsAndSingleImageStaysStill() {
        loadMedia(1, 3);
        QObject *gallery = player->property("currentImageView").value<QObject *>();
        QVERIFY(gallery);
        const QPoint start(500, 600);
        const QPoint end(445, 600);
        drag(start, end);
        QTRY_COMPARE_WITH_TIMEOUT(gallery->property("dragOffset").toReal(), -55.0, 1000);
        QTest::mouseRelease(&view, Qt::LeftButton, Qt::NoModifier, end);
        QTRY_COMPARE_WITH_TIMEOUT(gallery->property("dragOffset").toReal(), 0.0, 1000);
        QCOMPARE(gallery->property("index").toInt(), 0);

        loadMedia(1);
        gallery = player->property("currentImageView").value<QObject *>();
        QVERIFY(gallery);
        drag(start, QPoint(300, 600));
        QCOMPARE(gallery->property("dragOffset").toReal(), 0.0);
        QTest::mouseRelease(&view, Qt::LeftButton, Qt::NoModifier, QPoint(300, 600));
        QCOMPARE(gallery->property("index").toInt(), 0);
    }

    void touchImageDragSwitchesAndWraps() {
        loadMedia(1, 3);
        QObject *gallery = player->property("currentImageView").value<QObject *>();
        QVERIFY(gallery);
        const QPoint start(500, 600);
        const QPoint right(700, 600);
        QTest::touchEvent(&view, touchDevice).press(0, start, &view);
        QTest::qWait(50);
        QTest::touchEvent(&view, touchDevice).move(0, right, &view);
        QTRY_COMPARE_WITH_TIMEOUT(gallery->property("dragOffset").toReal(), 200.0, 1000);
        QTest::touchEvent(&view, touchDevice).release(0, right, &view);
        QTRY_COMPARE_WITH_TIMEOUT(gallery->property("index").toInt(), 2, 1000);
    }

    void fastImageFlickChangesImage() {
        loadMedia(1, 3);
        QObject *gallery = player->property("currentImageView").value<QObject *>();
        QVERIFY(gallery);
        const QPoint start(500, 600);
        const QPoint end(420, 600);
        QTest::mousePress(&view, Qt::LeftButton, Qt::NoModifier, start);
        QTest::qWait(35);
        QTest::mouseMove(&view, end);
        QTest::mouseRelease(&view, Qt::LeftButton, Qt::NoModifier, end);
        QTRY_COMPARE_WITH_TIMEOUT(gallery->property("index").toInt(), 1, 1000);
    }

    void secondTouchCancelsImageDrag() {
        loadMedia(1, 3);
        QObject *gallery = player->property("currentImageView").value<QObject *>();
        QVERIFY(gallery);
        const QPoint start(500, 600);
        const QPoint end(300, 600);
        const QPoint second(600, 800);
        QTest::touchEvent(&view, touchDevice).press(0, start, &view);
        QTest::touchEvent(&view, touchDevice).move(0, end, &view);
        QTRY_COMPARE_WITH_TIMEOUT(gallery->property("dragOffset").toReal(), -200.0, 1000);
        QTest::touchEvent(&view, touchDevice).stationary(0).press(1, second, &view);
        QTRY_COMPARE_WITH_TIMEOUT(gallery->property("dragOffset").toReal(), 0.0, 1000);
        QTest::touchEvent(&view, touchDevice).release(0, end, &view).release(1, second, &view);
        QCOMPARE(gallery->property("index").toInt(), 0);
    }

    void slideshowWaitsForDragAndResumesAfterRebound() {
        loadMedia(1, 3);
        QObject *gallery = player->property("currentImageView").value<QObject *>();
        QVERIFY(gallery);
        QVERIFY(player->setProperty("playbackRate", 4.0));
        const QPoint start(500, 600);
        const QPoint end(445, 600);
        drag(start, end);
        QTRY_COMPARE_WITH_TIMEOUT(gallery->property("dragOffset").toReal(), -55.0, 1000);
        QTest::qWait(900);
        QCOMPARE(gallery->property("index").toInt(), 0);
        QTest::mouseRelease(&view, Qt::LeftButton, Qt::NoModifier, end);
        QTRY_COMPARE_WITH_TIMEOUT(gallery->property("dragOffset").toReal(), 0.0, 1000);
        QTRY_COMPARE_WITH_TIMEOUT(gallery->property("index").toInt(), 1, 2500);
        QVERIFY(player->setProperty("playbackRate", 1.0));
    }

    void imageProgressIndicatorSelectsImage() {
        loadMedia(1, 3);
        QObject *gallery = player->property("currentImageView").value<QObject *>();
        QVERIFY(gallery);
        QTest::mouseClick(&view, Qt::LeftButton, Qt::NoModifier, QPoint(500, 1880));
        QTRY_COMPARE_WITH_TIMEOUT(gallery->property("index").toInt(), 1, 1000);
    }

    void userListsExcludeQtLengthProperty() {
        const QVariantMap user{{"name", "test"}, {"like", QStringList{"one"}}};
        const QVariantMap data{{"list", QVariantList{user}}};
        QVERIFY(QMetaObject::invokeMethod(view.rootObject(), "applyUserJson",
                                         Q_ARG(QVariant, QStringLiteral("file:///user.json")),
                                         Q_ARG(QVariant, data),
                                         Q_ARG(QVariant, QString())));
        const QVariantList users = view.rootObject()->property("userData").toList();
        QCOMPARE(users.size(), 1);
        QCOMPARE(users.first().toMap().value("like").toList(), QVariantList{QStringLiteral("one")});
    }
};

QTEST_MAIN(GestureTests)

#include "tst_gestures.moc"
