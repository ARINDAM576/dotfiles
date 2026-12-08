#!/usr/bin/env bash

mkdir -p ~/dotfiles/eww/.config/eww ~/dotfiles/.config

rsync -a --delete --exclude='.gitkeep' ~/.config/hypr/ ~/dotfiles/hypr/.config/hypr/
rsync -a --delete --exclude='.gitkeep' ~/.config/waybar/ ~/dotfiles/waybar/.config/waybar/
rsync -a --delete --exclude='.gitkeep' ~/.config/swaync/ ~/dotfiles/swaync/.config/swaync/
rsync -a --delete --exclude='.gitkeep' ~/.config/rofi/ ~/dotfiles/rofi/.config/rofi/
rsync -a --delete --exclude='.gitkeep' ~/.config/kitty/ ~/dotfiles/kitty/.config/kitty/
rsync -a --delete --exclude='.gitkeep' ~/.config/cava/ ~/dotfiles/cava/.config/cava/
rsync -a --delete --exclude='.gitkeep' ~/.config/Kvantum/ ~/dotfiles/Kvantum/.config/Kvantum/
rsync -a --delete --exclude='.gitkeep' ~/.config/matuwall/ ~/dotfiles/matuwall/.config/matuwall/
rsync -a --delete --exclude='.gitkeep' ~/.config/nwg-look/ ~/dotfiles/nwg-look/.config/nwg-look/
rsync -a --delete --exclude='.gitkeep' ~/.config/pypr/ ~/dotfiles/pypr/.config/pypr/
rsync -a --delete --exclude='.gitkeep' ~/.config/qt5ct/ ~/dotfiles/qt5ct/.config/qt5ct/
rsync -a --delete --exclude='.gitkeep' ~/.config/qt6ct/ ~/dotfiles/qt6ct/.config/qt6ct/
rsync -a --delete --exclude='.gitkeep' ~/.config/swaylock/ ~/dotfiles/swaylock/.config/swaylock/
rsync -a --delete --exclude='.gitkeep' ~/.config/vicinae/ ~/dotfiles/vicinae/.config/vicinae/
rsync -a --delete --exclude='.gitkeep' ~/.config/wofi/ ~/dotfiles/wofi/.config/wofi/
rsync -a --delete --exclude='.gitkeep' ~/.config/waypaper/ ~/dotfiles/waypaper/.config/waypaper/
cp -r ~/.config/tmux/tmux.conf ~/dotfiles/tmux/.config/tmux/
rsync -a --delete --exclude='.gitkeep' ~/.config/wluma/ ~/dotfiles/wluma/.config/wluma/
rsync -a --delete --exclude='.gitkeep' ~/.config/matugen/ ~/dotfiles/matugen/.config/matugen/
cp -r ~/.config/dolphinrc ~/dotfiles/.config/
cp -r ~/.config/katerc ~/dotfiles/.config/
cp -r ~/.config/kdeglobals ~/dotfiles/.config/
cp -r ~/.config/darklyrc ~/dotfiles/.config/
rsync -a --delete --exclude='.gitkeep' ~/.config/gtk-3.0/ ~/dotfiles/gtk/.config/gtk-3.0/
rsync -a --delete --exclude='.gitkeep' ~/.config/gtk-4.0/ ~/dotfiles/gtk/.config/gtk-4.0/
rsync -a --delete --exclude='.gitkeep' ~/.config/wlogout/ ~/dotfiles/wlogout/.config/wlogout/
rsync -a --delete --exclude='notes.txt' ~/.config/eww/ ~/dotfiles/eww/.config/eww/
