# -*- mode: ruby -*-
# Mini SOC Lab: Wazuh server + Windows endpoint + Kali attacker
# Jalankan: vagrant up            (semua VM)
#           vagrant up wazuh windows   (tanpa Kali, kalau RAM pas-pasan)
#
# RAM bisa diatur lewat environment variable sebelum vagrant up, contoh (PowerShell):
#   $env:WAZUH_RAM=4096; $env:WIN_RAM=3072; $env:KALI_RAM=2048; vagrant up

WAZUH_VERSION = ENV.fetch("WAZUH_VERSION", "4.14")
AGENT_VERSION = ENV.fetch("AGENT_VERSION", "4.14.11-1")

LAB_NET   = "192.168.56"
WAZUH_IP  = "#{LAB_NET}.10"
WIN_IP    = "#{LAB_NET}.20"
KALI_IP   = "#{LAB_NET}.30"

# Default disetel untuk laptop 16 GB (total VM ~9 GB, sisa untuk Windows host).
WAZUH_RAM = ENV.fetch("WAZUH_RAM", "4608").to_i
WIN_RAM   = ENV.fetch("WIN_RAM", "3072").to_i
KALI_RAM  = ENV.fetch("KALI_RAM", "1536").to_i

Vagrant.configure("2") do |config|
  config.vm.boot_timeout = 2400  # first boot Windows (sysprep) bisa >15 menit di laptop

  # ---------------------------------------------------------------- Wazuh server
  config.vm.define "wazuh", primary: true do |w|
    w.vm.box      = "bento/ubuntu-22.04"
    w.vm.hostname = "wazuh-server"
    w.vm.network "private_network", ip: WAZUH_IP
    # Dashboard bisa dibuka dari laptop: https://localhost:8443 atau https://192.168.56.10
    w.vm.network "forwarded_port", guest: 443, host: 8443, host_ip: "127.0.0.1"

    w.vm.provider "virtualbox" do |vb|
      vb.name   = "soclab-wazuh"
      vb.memory = WAZUH_RAM
      vb.cpus   = 2
    end

    w.vm.provision "shell", path: "scripts/wazuh-server/install-wazuh.sh",
      env: { "WAZUH_VERSION" => WAZUH_VERSION, "LAB_NET" => LAB_NET }
    w.vm.provision "shell", path: "scripts/wazuh-server/configure-agents.sh"
    w.vm.provision "shell", path: "scripts/wazuh-server/deploy-rules.sh"
  end

  # ------------------------------------------------------------ Windows endpoint
  config.vm.define "windows" do |win|
    win.vm.box           = "gusztavvargadr/windows-10"
    win.vm.hostname      = "win-endpoint"
    win.vm.communicator  = "winrm"
    win.vm.guest         = :windows
    win.vm.network "private_network", ip: WIN_IP

    win.vm.provider "virtualbox" do |vb|
      vb.name   = "soclab-windows"
      vb.memory = WIN_RAM
      vb.cpus   = 2
      vb.gui    = false
    end

    win.vm.provision "shell", path: "scripts/windows/setup-endpoint.ps1",
      args: ["-ManagerIp", WAZUH_IP, "-AgentVersion", AGENT_VERSION, "-StaticIp", WIN_IP]
  end

  # --------------------------------------------------------------- Kali attacker
  config.vm.define "kali", autostart: true do |k|
    k.vm.box      = "kalilinux/rolling"
    k.vm.hostname = "kali-attacker"
    k.vm.network "private_network", ip: KALI_IP

    k.vm.provider "virtualbox" do |vb|
      vb.name   = "soclab-kali"
      vb.memory = KALI_RAM
      vb.cpus   = 2
      vb.gui    = false
    end

    k.vm.provision "shell", path: "scripts/kali/setup-attacker.sh",
      env: { "WIN_IP" => WIN_IP, "WAZUH_IP" => WAZUH_IP }
  end
end
