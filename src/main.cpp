#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickWindow>
#include <QtEnvironmentVariables>

#include "rplayerdatareader.h"
#include "fonticon.h"

#ifdef Q_OS_IOS
extern "C" void ios_setIdleTimerDisabled(bool disabled);
#endif

int main(int argc, char *argv[])
{
    if (!qEnvironmentVariableIsSet("QT_SCALE_FACTOR")) {
#if defined(Q_OS_WIN) || defined(Q_OS_LINUX) || defined(Q_OS_MACOS)
        qputenv("QT_SCALE_FACTOR","0.25");
#else
        qputenv("QT_SCALE_FACTOR","0.4");
#endif
    }
    QGuiApplication app(argc, argv);

    QFontIcon::addFont(QString(":/qt/qml/")+MAIN_UI_NAME+"/res/fontawesome-webfont-v6.6.0-brands-400.ttf");
    QFontIcon::addFont(QString(":/qt/qml/")+MAIN_UI_NAME+"/res/fontawesome-webfont-v6.6.0-solid-900.ttf");
    QFontIcon::instance()->setColor(Qt::white);

    QPalette palette;
    QColor linkColor = QColor(0x00, 0xbf, 0xff);
    palette.setColor(QPalette::Link, linkColor);
    app.setPalette(palette);
    
    QQmlApplicationEngine engine;

    RPlayerDataReader rPlayerDataReader;
    engine.rootContext()->setContextProperty("rPlayerDataReader", &rPlayerDataReader);
    FontIcon fontIcon;
    engine.rootContext()->setContextProperty("fontIcon", &fontIcon);
    engine.rootContext()->setContextProperty("MAIN_UI_NAME", MAIN_UI_NAME);

    QObject::connect(
        &engine,
        &QQmlApplicationEngine::objectCreationFailed,
        &app,
        []() { QCoreApplication::exit(-1); },
        Qt::QueuedConnection);
    engine.loadFromModule(MAIN_UI_NAME, "Main");

#if defined(Q_OS_WIN) || defined(Q_OS_LINUX) || defined(Q_OS_MACOS)
    QList<QObject*> objList = engine.rootObjects();
    if (!objList.isEmpty()) {
        if (QQuickWindow *window = qobject_cast<QQuickWindow *>(objList.first())) {
            window->setMinimumSize(QSize(1080, 1920));
            window->resize(QSize(1080, 1920));
        }
    }
#endif

#ifdef Q_OS_IOS
    // Disable iOS idle timer so the screen doesn't dim during playback
    ios_setIdleTimerDisabled(true);
#endif

    return app.exec();
}
