#!/usr/bin/env bash
# Create hello.sh (shebang + echo Hello from the van), make it executable, run it.
printf '#!/usr/bin/env bash\necho Hello from the van\n' > hello.sh
chmod +x hello.sh
./hello.sh
