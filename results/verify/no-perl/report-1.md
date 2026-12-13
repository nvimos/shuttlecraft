# Verify run 1

2026-12-13 02:37, commit dd52dba-dirty, tree D:/ws/no-perl-out/Shuttlecraft

| result | check | what |
|---|---|---|
| passed | install-setup | install adds DEST\cmd to the user PATH |
| passed | install-setup | install writes the Terminal profile |
| failed | install-setup | the user PATH text differs after uninstall |
| failed | install-setup | the user PATH was ExpandString, now String |
| passed | install-setup | uninstall removes the Terminal profile |
