#!/usr/bin/env bash

exit_node="worker3"
remote_devices=(
    "worker1"
    "worker2"
)
install_on_local=true

auth_key=$(cat $HOME/personal/homelab/secrets/tailscale-auth-key)
declare exit_node_ip

install_tailscale(){
    if ! command -v tailscaled >/dev/null 2>&1; then
        curl -fsSL https://tailscale.com/install.sh | sh
    fi
}

setup_exit_node(){
    install_tailscale

    echo 'net.ipv4.ip_forward = 1' | sudo tee -a /etc/sysctl.d/99-tailscale.conf
    echo 'net.ipv6.conf.all.forwarding = 1' | sudo tee -a /etc/sysctl.d/99-tailscale.conf
    sudo sysctl -p /etc/sysctl.d/99-tailscale.conf

    if command -v firewall-cmd >/dev/null 2>&1; then
        firewall-cmd --permanent --add-masquerade
    fi

    sudo tailscale up \
        --auth-key="$auth_key" \
        --advertise-exit-node || true
}

setup_other_nodes(){
    install_tailscale

    sudo tailscale up \
        --auth-key="$auth_key" \
        --exit-node="$exit_node_ip" \
        --exit-node-allow-lan-access=true \
        --accept-dns=false || true
}

ssh_function(){
    local device func key ip
    device="$1"
    func="$2"
    key="$3"
    ip="$4"
    ssh -t "$device" "
    auth_key=\"$key\";
    exit_node_ip=\"$ip\";
    $(declare -f install_tailscale);
    $(declare -f setup_exit_node);
    $(declare -f setup_other_nodes);
    $func
    "
}

main(){
    ssh_function $exit_node setup_exit_node $auth_key
    exit_node_ip=$(ssh $exit_node "tailscale ip --4")

    local device
    for device in "${remote_devices[@]}"; do
        ssh_function $device setup_other_nodes $auth_key $exit_node_ip
    done

    if $install_on_local; then
        install_tailscale
        setup_other_nodes
    fi
}

main
