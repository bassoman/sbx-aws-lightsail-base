# .sbx_prompt.sh - Two-line prompt keeping the full VM name and path
unset PROMPT_COMMAND
export PS1='\[\033[01;32m\]✓ \u@\h\[\033[00m\]:\[\033[01;34m\]\w\[\033[00m\]\n\$ '

# run the following first time shell is started.
# echo 'source ./.sbx_prompt.sh' >> ~/.bashrc
# source ~/.bashrc
