#include "plugins.hpp"

#include <qdir.h>
#include <qfile.h>
#include <qmap.h>
#include <qregularexpression.h>
#include <qstandardpaths.h>

namespace caelestia::cli::common {

using Qt::StringLiterals::operator""_s;

QList<InstalledPlugin> installedPlugins() {
    static const QRegularExpression k_revision(u"^[0-9a-f]{12}$"_s);

    const auto data = QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation) + u"/caelestia"_s;
    QMap<QString, InstalledPlugin> found;

    const QDir store(data + u"/plugins"_s);
    for (const auto& id : store.entryList(QDir::Dirs | QDir::NoDotAndDotDot)) {
        QFile current(store.filePath(id + u"/current"_s));
        if (!current.open(QIODevice::ReadOnly))
            continue;
        const auto revision = QString::fromUtf8(current.readAll()).trimmed();
        if (k_revision.match(revision).hasMatch() &&
            QFile::exists(store.filePath(u"%1/%2/plugin.json"_s.arg(id, revision))))
            found.insert(id, { .id = id, .revision = revision });
    }

    // These are used over an installed one of the same name
    const QDir local(data + u"/plugins-local"_s);
    for (const auto& id : local.entryList(QDir::Dirs | QDir::NoDotAndDotDot)) {
        if (QFile::exists(local.filePath(id + u"/plugin.json"_s)))
            found.insert(id, { .id = id, .revision = {} });
    }

    return found.values();
}

} // namespace caelestia::cli::common
