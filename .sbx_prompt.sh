# .sbx_prompt.sh - Two-line prompt keeping the full VM name and path
unset PROMPT_COMMAND
export PS1='\[\033[01;32m\]✓ \u@\h\[\033[00m\]:\[\033[01;34m\]\w\[\033[00m\]\n\$ '

# run the following first time shell is started.
# echo 'source /c/Users/bass/dev/microVM/sbx-aws-lightsail-base/.sbx_prompt.sh' >> ~/.bashrc
# source ~/.bashrc

# or

# bake into the docker image
# COPY .sbx_prompt.sh /etc/profile.d/sbx_prompt.sh
# RUN chmod +r /etc/profile.d/sbx_prompt.sh && \
#     echo 'source /etc/profile.d/sbx_prompt.sh' >> /etc/bash.bashrcCOPY .sbx_prompt.sh /etc/profile.d/sbx_prompt.sh
