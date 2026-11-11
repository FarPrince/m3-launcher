#pragma once

#include <QObject>
#include <QPointer>
#include <QTimer>
#include <QVariantList>
#include <QWindow>
#include <QtQml/qqmlregistration.h>

// Requests "blur behind" for a set of rounded rectangles of a window.
//
// The request goes through KWindowSystem, which sends the region to KWin
// (ext-background-effect-v1 on Plasma 6.8). KWin hands it to whichever blur
// effect is loaded: Better Blur DX or the built-in Blur.
class BlurBehind : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QWindow *window READ window WRITE setWindow NOTIFY windowChanged)
    Q_PROPERTY(bool active READ active WRITE setActive NOTIFY activeChanged)
    // Each entry: { x, y, width, height, radius } in the window's logical pixels.
    Q_PROPERTY(QVariantList rects READ rects WRITE setRects NOTIFY rectsChanged)

public:
    explicit BlurBehind(QObject *parent = nullptr);
    ~BlurBehind() override;

    QWindow *window() const { return m_window; }
    void setWindow(QWindow *window);
    bool active() const { return m_active; }
    void setActive(bool active);
    QVariantList rects() const { return m_rects; }
    void setRects(const QVariantList &rects);

Q_SIGNALS:
    void windowChanged();
    void activeChanged();
    void rectsChanged();

private:
    void apply();

    QPointer<QWindow> m_window;
    bool m_active = false;
    bool m_applied = false;
    QVariantList m_rects;
    QTimer m_update;
};
