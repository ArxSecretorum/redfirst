# Only the command under test sees these wrappers. They let the same fixture
# check partial output and an ordinary complete scan on every platform.
RF_REAL_FIND=$(command -v find) || exit 1
RF_REAL_GREP=$(command -v grep) || exit 1
RF_REAL_AWK=$(command -v awk) || exit 1
export RF_REAL_FIND RF_REAL_GREP RF_REAL_AWK

mkdir .scan-tools || exit 1
for tool in find grep awk; do
    cp scan-tool.sh ".scan-tools/$tool" || exit 1
    chmod +x ".scan-tools/$tool" || exit 1
done
PATH="$PWD/.scan-tools:$PATH"
export PATH
