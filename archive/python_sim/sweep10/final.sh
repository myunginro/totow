cd /home/claude/kleinstaaten
PYTHONHASHSEED=0 python3 -m v10.run 400 4 '{"subvert_share":0.17}' 5000 > sweep10/final_4.txt 2>&1
PYTHONHASHSEED=0 python3 -m v10.run 300 8 '{"subvert_share":0.17}' 7000 > sweep10/final_8.txt 2>&1
echo done > sweep10/final.done
