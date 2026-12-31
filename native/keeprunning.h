#pragma once

#include <QEventLoopLocker>
#include <QObject>
#include <QtQml/qqmlregistration.h>

// Keeps the launcher running for as long as this object exists.
//
// Every KDE job (loading a runner, starting an app) holds a QEventLoopLocker,
// and Qt quits the application when the last one goes. The launcher has to stay
// for the next shortcut, so it holds one of its own.
class KeepRunning : public QObject
{
    Q_OBJECT
    QML_ELEMENT

public:
    using QObject::QObject;

private:
    QEventLoopLocker m_lock;
};
