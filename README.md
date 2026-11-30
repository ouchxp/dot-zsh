# dot-zsh
Personal Zsh config

## Usage
Run the steps in this order on a new laptop.

### 1. Clone to ~/.zsh folder
HTTPS is used because no SSH key exists yet.
```git clone https://github.com/ouchxp/dot-zsh.git ~/.zsh```

### 2. Install brew and packages
`.zshrc` needs brew and starship, so run this before opening a new shell.
```sh ~/.zsh/brew.sh```

### 3. Install plugins and create links for .zshrc and .zshenv
This script uses zsh syntax, so run it with `zsh`.
```zsh ~/.zsh/install.sh```

### 4. Create SSH key (optional)
```sh ~/.zsh/ssh.sh```
