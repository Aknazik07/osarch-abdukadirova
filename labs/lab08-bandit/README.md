| Level | Command | Reasoning |
| :--- | :--- | :--- |
| 0 | ssh bandit0@bandit.labs.overthewire.org -p 2220 | The server listens on port 2220 rather than standard SSH port 22, so -p 2220 is required to connect. |
| 1 | cat ./- | Passing a relative path ./- prevents the shell and cat from treating a single dash as standard input or an option flag. |
| 2 | cat "spaces in this filename" | Double quotes keep spaces inside one filename argument so the shell does not split it into separate words. |
| 3 | cat inhere/.hidden | A leading dot marks a hidden file in Unix, so its full name must be specified explicitly or matched with dot-aware listing. |
| 4 | file ./-file* | The file utility inspects file contents rather than extensions to identify plain ASCII text among binary or data files. |
| 5 | find . -type f -size 1033c ! -executable | Combining file type, exact byte size (1033c), and non-executable filtering narrows the search to the single matching target file. |
| 6 | find / -type f -user bandit7 -group bandit6 -size 33c 2>/dev/null | Filtering across the filesystem by owner, group, and byte size locates the file while 2>/dev/null hides permission-denied errors. |
| 7 | grep -w "millionth" data.txt | Matching the keyword "millionth" as a whole word isolates the line containing the next password inside a large text file. |
| 8 | sort data.txt \| uniq -u | Sorting lines first groups identical entries together so uniq -u can filter out duplicates and keep only the unique line. |
| 9 | strings data.txt \| grep "=" | Extracting printable character sequences with strings filters out binary noise before grep finds the lines with = signs. |
| 10 | base64 -d data.txt | Decoding the Base64-encoded contents of data.txt turns the encoded string back into readable text. |
| 11 | cat data.txt \| tr 'A-Za-z' 'N-ZA-Mn-za-m' | Translating both uppercase and lowercase Latin letters by 13 positions reverses ROT13 ciphering while leaving digits and symbols intact. |
| 12 | xxd -r ~/data.txt > file.bin followed by repeated file checks and gzip -d, bzip2 -d, or tar -xf in a temporary directory | Converting the hex dump back to binary with xxd -r lets you peel nested gzip, bzip2, and tar layers one by one according to file output until reaching plain text. |
