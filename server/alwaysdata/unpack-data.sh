set -e
umask 077
cd slowka
if [ -e data-old ]; then
    echo "Na serwerze jest już folder slowka/data-old. Sprawdź, czy go potrzebujesz, i usuń go." >&2
    exit 1
fi
trap 'rm -rf new' EXIT
rm -rf new
mkdir new
tar -xzf - -C new
mv data data-old
mv new data
