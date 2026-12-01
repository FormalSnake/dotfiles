# launchd agents do not read these; each one sets its own.
set -gx ANDROID_HOME ~/Library/Android/sdk
set -gx JAVA_HOME /Library/Java/JavaVirtualMachines/zulu-21.jdk/Contents/Home
fish_add_path --append $ANDROID_HOME/platform-tools $ANDROID_HOME/emulator $ANDROID_HOME/cmdline-tools/latest/bin
