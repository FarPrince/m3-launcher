#include "blurbehind.h"

#include <QRegion>
#include <QVariantMap>
#include <algorithm>
#include <cmath>

#ifdef M3BLUR_HAVE_KWINDOWSYSTEM_HEADERS
#include <KWindowEffects>
#else
// Same declaration as <KWindowEffects>; the symbol is exported by libKF6WindowSystem.
namespace KWindowEffects
{
Q_DECL_IMPORT void enableBlurBehind(QWindow *window, bool enable, const QRegion &region);
}
#endif

namespace
{
// A rounded rectangle as a region: one-pixel strips for the corner rows.
QRegion roundedRect(const QRect &rect, int radius)
{
    radius = std::clamp(radius, 0, std::min(rect.width(), rect.height()) / 2);
    QRegion region(rect.adjusted(0, radius, 0, -radius));
    for (int row = 0; row < radius; ++row) {
        const double dy = radius - row - 0.5;
        const int inset = static_cast<int>(std::ceil(radius - std::sqrt(radius * radius - dy * dy)));
        const int width = rect.width() - 2 * inset;
        if (width <= 0) {
            continue;
        }
        region += QRect(rect.x() + inset, rect.y() + row, width, 1);
        region += QRect(rect.x() + inset, rect.bottom() - row, width, 1);
    }
    return region;
}
}

BlurBehind::BlurBehind(QObject *parent)
    : QObject(parent)
{
    // Several properties usually change together; send one request for all of them.
    m_update.setSingleShot(true);
    m_update.setInterval(0);
    connect(&m_update, &QTimer::timeout, this, &BlurBehind::apply);
}

BlurBehind::~BlurBehind()
{
    if (m_window && m_applied) {
        KWindowEffects::enableBlurBehind(m_window, false, QRegion());
    }
}

void BlurBehind::setWindow(QWindow *window)
{
    if (m_window == window) {
        return;
    }
    if (m_window) {
        if (m_applied) {
            KWindowEffects::enableBlurBehind(m_window, false, QRegion());
            m_applied = false;
        }
        // The connection's receiver is the timer, not this object.
        disconnect(m_window, nullptr, &m_update, nullptr);
    }
    m_window = window;
    if (m_window) {
        // The Wayland surface only exists while the window is shown.
        connect(m_window, &QWindow::visibleChanged, &m_update, qOverload<>(&QTimer::start));
    }
    Q_EMIT windowChanged();
    m_update.start();
}

void BlurBehind::setActive(bool active)
{
    if (m_active == active) {
        return;
    }
    m_active = active;
    Q_EMIT activeChanged();
    m_update.start();
}

void BlurBehind::setRects(const QVariantList &rects)
{
    if (m_rects == rects) {
        return;
    }
    m_rects = rects;
    Q_EMIT rectsChanged();
    m_update.start();
}

void BlurBehind::apply()
{
    if (!m_window) {
        return;
    }

    QRegion region;
    if (m_active) {
        for (const QVariant &entry : std::as_const(m_rects)) {
            const QVariantMap map = entry.toMap();
            const QRect rect(qRound(map.value(QStringLiteral("x")).toDouble()), qRound(map.value(QStringLiteral("y")).toDouble()),
                             qRound(map.value(QStringLiteral("width")).toDouble()), qRound(map.value(QStringLiteral("height")).toDouble()));
            if (rect.isValid()) {
                region += roundedRect(rect, qRound(map.value(QStringLiteral("radius")).toDouble()));
            }
        }
    }

    // An empty region would mean "the whole window" to KWindowSystem, so only
    // enable blur when there is something to blur.
    const bool enable = !region.isEmpty();
    if (!enable && !m_applied) {
        return;
    }
    KWindowEffects::enableBlurBehind(m_window, enable, region);
    m_applied = enable;
}
