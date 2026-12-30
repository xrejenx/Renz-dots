#pragma once

#include <qlist.h>
#include <qstring.h>

namespace caelestia::cli::common {

struct InstalledPlugin {
    QString id;
    // The copy installed, or empty for one being worked on in plugins-local
    QString revision;
};

// The shell plugins installed for this user, by id. The shell's scripts/caelestia-plugins.py puts them there
[[nodiscard]] QList<InstalledPlugin> installedPlugins();

} // namespace caelestia::cli::common
