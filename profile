# ~/.profile: executed by the command interpreter for login shells.
# This file is not read by bash(1), if ~/.bash_profile or ~/.bash_login
# exists.
# see /usr/share/doc/bash/examples/startup-files for examples.
# the files are located in the bash-doc package.

# the default umask is set in /etc/profile; for setting the umask
# for ssh logins, install and configure the libpam-umask package.
#umask 022

# if running bash
if [ -n "$BASH_VERSION" ]; then
    # include .bashrc if it exists
    if [ -f "$HOME/.bashrc" ]; then
        . "$HOME/.bashrc"
    fi
fi

# set PATH so it includes user's private bin if it exists
if [ -d "$HOME/.bin" ] ; then
    PATH="$HOME/.bin:$PATH"
fi

#if [ -d "$HOME/.pyenv/bin" ] ; then
#    export PATH="$HOME/.pyenv/bin:$PATH"
#    eval "$(pyenv init -)"
#    eval "$(pyenv virtualenv-init -)"
#fi

export PATH="$HOME/.cargo/bin:$PATH"

# uv
export PATH="$HOME/.local/bin:$PATH"

# elan (Lean toolchain)
export PATH="$HOME/.elan/bin:$PATH"

# Man pages of my own tools (git hunks --help). Gentoo sets MANPATH, and then
# man-db stops deriving man directories from PATH, so add this one here.
export MANPATH="$HOME/.local/share/man${MANPATH:+:$MANPATH}"

# Android Studio: user JVM options kept outside the versioned config directory.
export STUDIO_VM_OPTIONS="$HOME/.config/android-studio/studio64.vmoptions"
