GO_LATEST=$(curl -fsSL https://go.dev/VERSION?m=text | sed -n '1p')
##echo $GO_LATEST
wget https://go.dev/dl/${GO_LATEST}.linux-amd64.tar.gz -O /tmp/${GO_LATEST}.linux-amd64.tar.gz
sudo rm -rf /usr/local/go
sudo tar -C /usr/local -xzf /tmp/${GO_LATEST}.linux-amd64.tar.gz

PROFILE_FILE="$HOME/.profile"

grep -qxF 'export PATH=$PATH:/usr/local/go/bin' $PROFILE_FILE || echo 'export PATH=$PATH:/usr/local/go/bin' >> $PROFILE_FILE

##настройка GOPATH

mkdir -p ~/go/{bin,src,pkg}
grep -qxF 'export GOPATH=$HOME/go' $PROFILE_FILE || echo 'export GOPATH=$HOME/go' >> $PROFILE_FILE
grep -qxF 'export PATH=$PATH:$GOPATH/bin' $PROFILE_FILE || echo 'export PATH=$PATH:$GOPATH/bin' >> $PROFILE_FILE

source "$PROFILE_FILE"

go version

echo "GO SUCCESFULL INSTALL!!!"
 
