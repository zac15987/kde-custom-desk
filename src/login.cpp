// Saves the login screen's settings the way System Settings does: through Plasma Login Manager's own helper, which asks for the password.
// The helper replaces /etc/plasmalogin.conf with `config` and its folder of wallpapers with the files we hand over.
#include <KAuth/Action>
#include <KAuth/ExecuteJob>
#include <QCoreApplication>
#include <QDBusUnixFileDescriptor>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <cstdio>

// 0 saved, 1 failed (reason on stderr), 3 the password was not given
extern "C" int custom_panel_save_login(const char *config, const char *image)
{
    int argc = 1;
    char name[] = "custom-panel-config";
    char *argv[] = {name, nullptr};
    QCoreApplication app(argc, argv);

    QVariantMap args{{QStringLiteral("config"), QString::fromUtf8(config)}};
    QStringList files;
    const auto add = [&](const QString &as, const QString &path) {
        QFile f(path);
        if (!f.open(QIODevice::ReadOnly))
            return false;
        files << as;
        args.insert(QStringLiteral("_fd_") + as, QVariant::fromValue(QDBusUnixFileDescriptor(f.handle()))); // keeps its own copy of the handle
        return true;
    };
    const QString path = QString::fromUtf8(image);
    const QFileInfo info(path);
    bool ok = true;
    if (!path.isEmpty() && info.isDir()) { // a wallpaper package
        ok = add(info.fileName() + QStringLiteral("/metadata.json"), path + QStringLiteral("/metadata.json"));
        for (const QString &sub : {QStringLiteral("/contents/images/"), QStringLiteral("/contents/images_dark/")})
            for (const QString &f : QDir(path + sub).entryList(QDir::Files))
                ok = add(info.fileName() + sub + f, path + sub + f) && ok;
    } else if (!path.isEmpty()) {
        ok = add(info.fileName(), path);
    }
    if (!ok) {
        fprintf(stderr, "讀不到桌布檔案：%s\n", image);
        return 1;
    }
    args.insert(QStringLiteral("wallpapers"), files);

    KAuth::Action action(QStringLiteral("org.kde.kcontrol.kcmplasmalogin.save"));
    action.setHelperId(QStringLiteral("org.kde.kcontrol.kcmplasmalogin"));
    action.setArguments(args);
    action.setTimeout(10 * 60 * 1000); // time to type the password
    KAuth::ExecuteJob *job = action.execute();
    if (job->exec())
        return 0;
    if (job->error() == KAuth::ActionReply::UserCancelledError || job->error() == KAuth::ActionReply::AuthorizationDeniedError)
        return 3;
    fprintf(stderr, "%s\n", qPrintable(job->errorString().isEmpty() ? QStringLiteral("KAuth error %1").arg(job->error()) : job->errorString()));
    return 1;
}
