# ssh-config-composer

Compose an ssh config from host fragments. Fragments live in a directory and are read in filename order, so a later file can override an earlier host block.

```sh
bin/ssh-config-build --fragments examples/fragments --out build/ssh_config
```
