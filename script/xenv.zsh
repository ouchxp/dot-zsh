# pyenv
[ -r ~/.pyenv ] && export PATH="/usr/local/opt/python/libexec/bin:$PATH" || true
export PATH="$PYENV_ROOT/bin:$PATH"
[ -r ~/.pyenv ] && eval "$(pyenv init - --no-rehash)" || true
# [ -r ~/.pyenv ] && eval "$(pyenv virtualenv-init -)" # this command is optional

# jenv, Graal will provide a node and npm binary, but we do not want that
# Disabled: with no Java versions added to jenv, it leaves JAVA_HOME empty and adds about 110 ms.
# [ -r ~/.jenv ] \
#     && eval "$(jenv init --no-rehash -)" \
#     && [ -f ~/.jenv/shims/node ] \
#     && /bin/rm ~/.jenv/shims/node \
#     && /bin/rm ~/.jenv/shims/npm || true

# nodenv, --no-rehash saves about 40 ms: run `nodenv rehash` after `npm install -g`
export PATH="$HOME/.nodenv/bin:$PATH"
[ -r ~/.nodenv ] && eval "$(nodenv init - --no-rehash)" || true

# rbenv
[ -r ~/.rbenv ] && eval "$(rbenv init -)" || true

# nix
if [ -e ~/.nix-profile/etc/profile.d/nix.sh ]; then . ~/.nix-profile/etc/profile.d/nix.sh; fi # added by Nix installer

# direnv
command -v direnv &> /dev/null && eval "$(direnv hook zsh)"

### Node version in the prompt, looked up in the background ###
# Keep this last: it runs `node`, so PATH must be final.

# Starship's own nodejs module waits for `node --version`, which takes about 0.3s through nodenv.
# This runs the same command after each prompt is drawn, then fills in the result.
# starship.toml shows NODE_PROMPT_OK in green and NODE_PROMPT_BAD in red.
_node_prompt_start() {
  local dir=$PWD
  while [[ $dir != / && ! -e $dir/package.json && ! -e $dir/.nvmrc && ! -e $dir/.node-version ]]; do dir=${dir:h}; done
  [[ $dir == / || $dir != $_node_prompt_dir ]] && unset NODE_PROMPT_OK NODE_PROMPT_BAD
  _node_prompt_dir=$dir
  _node_prompt_close
  [[ $dir == / ]] && return
  exec {_node_prompt_fd}< <(node --version 2>/dev/null)
  zle -F $_node_prompt_fd _node_prompt_finish
}

_node_prompt_finish() {
  local version before="$NODE_PROMPT_OK|$NODE_PROMPT_BAD"
  IFS= read -r -u $1 version
  _node_prompt_close
  unset NODE_PROMPT_OK NODE_PROMPT_BAD
  if [[ -z $version ]]; then
    export NODE_PROMPT_BAD='node failed'
  elif [[ $(whence -p node) != $NODENV_ROOT/shims/node ]]; then
    export NODE_PROMPT_BAD="$version not from nodenv"
  else
    export NODE_PROMPT_OK=$version
  fi
  [[ $before != "$NODE_PROMPT_OK|$NODE_PROMPT_BAD" ]] && zle reset-prompt
}

# unset, not empty: zsh makes this an integer, so an empty value would become 0 and close stdin
_node_prompt_close() {
  (( ${+_node_prompt_fd} )) || return 0
  zle -F $_node_prompt_fd
  exec {_node_prompt_fd}<&-
  unset _node_prompt_fd
}

autoload -Uz add-zsh-hook
add-zsh-hook precmd _node_prompt_start
_node_prompt_start
