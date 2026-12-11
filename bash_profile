# Sourced by bash for login shells, in place of ~/.profile (bash skips that one
# while this file exists). Everything lives in ~/.profile; it sources ~/.bashrc
# for bash itself.
#
# GDM starts the GNOME session through a login shell, so what ~/.profile
# exports is the environment of the whole graphical session, applications
# started from the menu included. It takes effect at the next login.
if [[ -f ~/.profile ]] ; then
	. ~/.profile
fi
