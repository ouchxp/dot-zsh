mkdir ~/.zinit
git clone https://github.com/zdharma-continuum/zinit.git ~/.zinit/bin

autoload -U compaudit
compaudit | xargs chmod g-w

# dotfiles
if [ -f ~/.zshrc ]; then
    mv ~/.zshrc ~/.zshrc.backup
fi
if [ -f ~/.zshenv ]; then
    mv ~/.zshenv ~/.zshenv.backup
fi
if [ ! -f ~/.z ]; then
    touch ~/.z
fi
ln -s ~/.zsh/.zshrc ~/.zshrc
ln -s ~/.zsh/.zshenv ~/.zshenv
ln -s ~/.zsh/.hushlogin ~/.hushlogin
ln -s ~/.zsh/.huskyrc ~/.huskyrc
ln -s ~/.zsh/.bat.conf ~/.bat.conf
ln -s ~/.zsh/.myclirc ~/.myclirc
ln -s ~/.zsh/.global_gitignore ~/.gitignore
git config --global core.excludesfile "~/.gitignore"
mkdir -p ~/.config/ghostty
ln -s ~/.zsh/config.ghostty ~/.config/ghostty/config.ghostty
mkdir -p ~/.config/leaf
ln -s ~/.zsh/leaf_config.toml ~/.config/leaf/config.toml

# Vim
git clone --depth=1 https://github.com/amix/vimrc.git ~/.vim_runtime
sh ~/.vim_runtime/install_basic_vimrc.sh

# KeyBindings
mkdir -p ~/Library/KeyBindings
ln -s ~/.zsh/DefaultKeyBinding.dict ~/Library/KeyBindings/DefaultKeyBinding.dict

# Misc
defaults write com.jetbrains.intellij ApplePressAndHoldEnabled -bool false
defaults write com.apple.dock tilesize -int 54
defaults write com.apple.dock show-recents -bool false
defaults write com.apple.dock mineffect -string scale
defaults write com.apple.finder FXPreferredViewStyle -string Nlsv
defaults write NSGlobalDomain com.apple.keyboard.fnState -bool true
defaults write NSGlobalDomain NSAutomaticDashSubstitutionEnabled -bool false
defaults write NSGlobalDomain NSAutomaticQuoteSubstitutionEnabled -bool false

git config --global pull.ff only
