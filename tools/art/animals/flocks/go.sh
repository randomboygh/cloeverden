#!/bin/bash
python3 -I -c "import sys; sys.path.insert(0,'/tmp/w/birds'); import runpy; runpy.run_path('/tmp/w/birds/$1', run_name='__main__')"
