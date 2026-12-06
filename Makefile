# Shortcut perintah lab. Pakai: make up / make status / make bruteforce / dst.
.PHONY: up up-core halt destroy status creds rules brute

up:            ## Bangun semua VM
	vagrant up

up-core:       ## Bangun Wazuh + Windows saja (hemat RAM)
	vagrant up wazuh windows

halt:          ## Matikan semua VM
	vagrant halt

destroy:       ## Hapus semua VM
	vagrant destroy -f

status:        ## Cek kesehatan lab
	vagrant ssh wazuh -c "sudo bash /vagrant/scripts/wazuh-server/verify-lab.sh"

creds:         ## Tampilkan kredensial dashboard
	cat output/credentials.txt

rules:         ## Deploy ulang custom rules
	vagrant provision wazuh

brute:         ## Jalankan skenario 01 brute force
	vagrant ssh kali -c "bash /vagrant/scenarios/01-brute-force-smb/run.sh"
