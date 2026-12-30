set -e
umask 077
mkdir -p slowka/data
cd slowka
trap 'rm -rf new' EXIT
rm -rf new old
mkdir new
tar -xzf - -C new
if [ -e program ]; then mv program old; fi
mv new/program new/settings .
rm -rf old
