#!/bin/bash
##############################################################################
# install.sh
# This script creates symlinks from the home directory to any desired dotfiles
# in ~/dotfiles
##############################################################################

##### Constants
NC='\033[0m'
RED='\033[0;31m'
GREEN='\033[0;32m'
BROWN='\033[0;33m'
CYAN='\033[0;36m'

BOLD=$(tput bold 2>/dev/null)
NORMAL=$(tput sgr0 2>/dev/null)

##### Variables

# Note the directory that the install.sh script was launched from.
dir="$(cd "$(dirname "$0")" && pwd)"
olddir=~/.dotfiles_old       # old dotfiles backup directory

##### Functions
function program_is_installed {
    type $1 > /dev/null 2>&1
}

# list of files/folders to symlink in home dir
files=(vimrc 
       gvimrc 
       bashrc 
       tmux.conf 
       zshrc
       editorconfig
       rtorrent.rc)

#####

if ! program_is_installed "zsh" && program_is_installed "apt-get"; then
    echo -e "\n${BOLD}Installing zsh...${NORMAL}"
    sudo DEBIAN_FRONTEND=noninteractive apt-get install -y zsh
fi
if program_is_installed "zsh" && program_is_installed "apt-get" \
    && [ "$(getent passwd "$(id -un)" | cut -d: -f7)" != "$(command -v zsh)" ]; then
    sudo chsh -s "$(command -v zsh)" "$(id -un)"
fi

# check preconditions
if ! program_is_installed "git"; then
    echo -e "${RED}${BOLD}ERROR:${NORMAL}${NC} git must be installed."
    exit 1
fi
if ! program_is_installed "vim"; then
    echo -e "${RED}${BOLD}ERROR:${NORMAL}${NC} vim must be installed."
    exit 1
fi
if ! program_is_installed "zsh"; then
    echo -e "${RED}${BOLD}ERROR:${NORMAL}${NC} zsh must be installed."
    exit 1
fi

echo ""
echo "************************************************************************"
echo "*                                                                      *"
echo "*                      Dotfiles Bootstrap Script                       *"
echo "*                                                                      *"
echo "************************************************************************"

sleep 3

# install oh-my-zsh
echo -e "\n${BOLD}Installing Oh-My-Zsh...${NORMAL}"
RUNZSH=no CHSH=no OVERWRITE_CONFIRMATION=no sh -c "$(curl --progress-bar -L https://raw.github.com/robbyrussell/oh-my-zsh/master/tools/install.sh)"

# create dotfiles_old in homedir
if ! [ -d $olddir ]; then
    echo "Creating $olddir for backup of any existing dotfiles in ~"
    mkdir -p $olddir
fi

# move any existing dotfiles in homedir to dotfiles_old directory, then create
# symlinks
echo -e "\n${BOLD}Backing up existing dotfiles...${NORMAL}"
existing_dotfile_count=0
for file in ${files[*]}; do
    if [ -f ~/.$file ] && ! [ -L ~/.$file ]; then
        echo ".$file -> ~/.dotfiles_old/$file"
        mv ~/.$file ~/.dotfiles_old/$file
        let existing_dotfile_count=existing_dotfile_count+1
    fi
done
if [ $existing_dotfile_count -eq 0 ]; then
    echo -e "${BROWN}No pre-existing dotfiles to back up.${NC}"
fi

echo -e "\n${BOLD}Creating missing symbolic links...${NORMAL}"
missing_symlink_count=0
for file in ${files[*]}; do
    if ! [ -L ~/.$file ]; then
        echo ".$file -> $dir/$file"
        ln -s $dir/$file ~/.$file
        let missing_symlink_count=missing_symlink_count+1
    fi
done
if [ $missing_symlink_count -eq 0 ]; then
    echo -e "${BROWN}No missing symlinks to link.${NC}"
fi

# symlink executables from bin/ into ~/.local/bin
echo -e "\n${BOLD}Linking bin/ scripts into ~/.local/bin...${NORMAL}"
mkdir -p ~/.local/bin
bin_symlink_count=0
for script in "$dir"/bin/*; do
    [ -e "$script" ] || continue
    target=~/.local/bin/$(basename "$script")
    if ! [ -L "$target" ]; then
        echo "$(basename "$script") -> $script"
        ln -s "$script" "$target"
        let bin_symlink_count=bin_symlink_count+1
    fi
done
if [ $bin_symlink_count -eq 0 ]; then
    echo -e "${BROWN}No missing bin symlinks to link.${NC}"
fi

# symlink Claude Code's user settings: model, theme, permissions, and the hooks
# that drive the tmux status badges. Changing a setting from inside Claude (with
# /model or /config) edits this repo's copy, so those changes show up in git.
echo -e "\n${BOLD}Linking Claude Code settings...${NORMAL}"
mkdir -p ~/.claude
if [ -f ~/.claude/settings.json ] && ! [ -L ~/.claude/settings.json ]; then
    echo "settings.json -> ~/.dotfiles_old/claude-settings.json"
    mv ~/.claude/settings.json ~/.dotfiles_old/claude-settings.json
fi
if ! [ -L ~/.claude/settings.json ]; then
    echo "~/.claude/settings.json -> $dir/claude/settings.json"
    ln -s "$dir"/claude/settings.json ~/.claude/settings.json
else
    echo -e "${BROWN}Claude settings already linked.${NC}"
fi

# link Rex's config directory. Rex for Mac only runs key bindings and actions
# from the Mac's own config, never a remote host's, so every machine loads these files.
echo -e "\n${BOLD}Linking Rex config...${NORMAL}"
mkdir -p ~/.config
if [ -d ~/.config/rex ] && ! [ -L ~/.config/rex ]; then
    echo "~/.config/rex -> ~/.dotfiles_old/rex"
    rm -rf ~/.dotfiles_old/rex
    mv ~/.config/rex ~/.dotfiles_old/rex
fi
if ! [ -L ~/.config/rex ]; then
    echo "~/.config/rex -> $dir/rex"
    ln -s "$dir"/rex ~/.config/rex
else
    echo -e "${BROWN}Rex config already linked.${NC}"
fi

# if vim-plug is not installed, then install it.
echo -e "\n${BOLD}Installing vim-plug...${NORMAL}"
if ! [ -f ~/.vim/autoload/plug.vim ]; then
    curl -fLo ~/.vim/autoload/plug.vim --create-dirs \
        https://raw.githubusercontent.com/junegunn/vim-plug/master/plug.vim
else
    echo -e "${BROWN}You already have vim-plug installed.${NC}"
fi

# Install Vim plugins
echo -e "\n${BOLD}Installing vim-plug plugins...${NORMAL} ${CYAN}(you may need to press ENTER)${NC}"
sleep 1
vim -i NONE --cmd "let g:bootstrap=1" -c "silent! source ~/.vimrc" -c "PlugUpdate --sync" -c "qall!"

echo -e "\n${GREEN}${BOLD}SUCCESS:${NORMAL}${NC} Completed bootstrapping. Cowboy up!"
