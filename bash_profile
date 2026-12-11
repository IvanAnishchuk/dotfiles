# /etc/skel/.bash_profile

# This file is sourced by bash for login shells.  The following line
# runs your .bashrc and is recommended by the bash info pages.
if [[ -f ~/.bashrc ]] ; then
	. ~/.bashrc
fi

# GDM starts the GNOME session through a login shell, so the exports below are
# the environment of the whole graphical session (applications started from the
# menu included). ~/.bashrc returns early there, since that shell is not
# interactive; bash never reads ~/.profile while this file exists.

# uv
export PATH="$HOME/.local/bin:$PATH"

# Android Studio: user JVM options kept outside the versioned config directory.
export STUDIO_VM_OPTIONS="$HOME/.config/android-studio/studio64.vmoptions"
