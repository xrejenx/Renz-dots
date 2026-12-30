#include <qtest.h>

#include "common/plugins.hpp"
#include "common.hpp"

using namespace caelestia::cli::test;
namespace common = caelestia::cli::common;

namespace {

class TestPlugins : public QObject, protected Sandbox {
    Q_OBJECT

private:
    static QString dataDir() { return qEnvironmentVariable("XDG_DATA_HOME") + u"/caelestia"_s; }

    static QStringList listed() {
        const auto installed = common::installedPlugins();
        QStringList out;
        for (const auto& plugin : installed)
            out << plugin.id + u' ' + plugin.revision;
        return out;
    }

private slots:

    void initTestCase() { setupEnvironment(); }

    void init() { QVERIFY(QDir(dataDir()).removeRecursively()); }

    void nothingInstalled() { QVERIFY(common::installedPlugins().isEmpty()); }

    void listsTheCurrentRevision() {
        writeFile(dataDir() + u"/plugins/phone/current"_s, "8cb95bf1225d\n");
        writeFile(dataDir() + u"/plugins/phone/8cb95bf1225d/plugin.json"_s, "{}");
        writeFile(dataDir() + u"/plugins/builds/current"_s, "7568a1f89551");
        writeFile(dataDir() + u"/plugins/builds/7568a1f89551/plugin.json"_s, "{}");
        QCOMPARE(listed(), (QStringList{ u"builds 7568a1f89551"_s, u"phone 8cb95bf1225d"_s }));
    }

    void skipsHalfInstalledOnes() {
        writeFile(dataDir() + u"/plugins/nofiles/current"_s, "8cb95bf1225d");
        writeFile(dataDir() + u"/plugins/nocurrent/8cb95bf1225d/plugin.json"_s, "{}");
        writeFile(dataDir() + u"/plugins/odd/current"_s, "../../etc");
        QVERIFY(common::installedPlugins().isEmpty());
    }

    void localOneReplacesTheInstalledOne() {
        writeFile(dataDir() + u"/plugins/builds/current"_s, "7568a1f89551");
        writeFile(dataDir() + u"/plugins/builds/7568a1f89551/plugin.json"_s, "{}");
        writeFile(dataDir() + u"/plugins-local/builds/plugin.json"_s, "{}");
        QCOMPARE(listed(), (QStringList{ u"builds "_s }));
    }
};

} // namespace

QTEST_GUILESS_MAIN(TestPlugins)

#include "plugins_test.moc"
