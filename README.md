# soc-lab-setup
SOC lab setup, includes whole process of setting up Elasticsearch+Kibana and installing elastic agent on different Virtual machines

| Command | Purpose |
|---|---|
| `docker compose up -d` | Creates (if needed) and starts containers. |
| `docker compose start` | Starts existing stopped containers. |
| `docker compose stop` | Stops running containers without removing them. |
| `docker compose down` | Stops and removes containers and network. |
| `docker compose restart` | Restarts existing containers. |

---

```
soc-lab/
│
├── README.md
│
├── docker/
│   ├── docker-compose.yml
│   └── .env.example
│
├── scripts/
│   ├── 01-start-elastic-stack.sh
│   ├── 02-setup-fleet.sh
│   ├── 03-health-check.sh
│   ├── 04-stop-elastic-stack.sh
│   └── 05-remove-elastic-stack.sh
│
├── fleet/
│   └── certificates/
│
├── windows/
│   ├── install-elastic-agent.ps1
│   ├── agent-status.ps1
│   ├── agent-start.ps1
│   ├── agent-stop.ps1
│   └── install-sysmon.ps1
│
└──  detections/
    └── README.md

```

---

# Setup

### Docker Compose and Configure env file

- Cloned the repository in my Ubuntu server
- Made sure my tailscale configuration on both the server as well as the firewall allowes access to required ports

```
soc-lab ❯ ls
docker  README.md  scripts
soc-lab ❯ cd docker/
docker ❯ ls -la
-rw-rw-r-- 1 userver userver 1170 Nov 20 23:25 docker-compose.yml
-rw-rw-r-- 1 userver userver    0 Nov 20 23:25 .env.example
```

- I have docker compose which starts elasticsearch and kibana
- Also have a .env.example file which must store passwords

- copy .env.example to .env

```
cd ~/soc-lab/docker

docker ❯ cp .env.example .env
docker ❯ chmod 600 .env
docker ❯ nano .env

docker ❯ ls -la

drwxrwxr-x 2 userver userver 4096 Dec  1 13:27 .
drwxrwxr-x 6 userver userver 4096 Dec  1 13:24 ..
-rw-rw-r-- 1 userver userver 1269 Dec  1 13:24 docker-compose.yml
-rw------- 1 userver userver  364 Dec  1 12:55 .env
-rw-rw-r-- 1 userver userver  369 Dec  1 13:27 .env.example
docker ❯ 
```

- Generate a persistent 32-byte key (64 hexadecimal characters)

```
docker ❯ openssl rand -hex 32
577a9b79[redacted]8bfb4094cb
```

Copy the key and add it to docker/.env

```
KIBANA_ENCRYPTION_KEY=replace_with_a_strong_encryption_key
```

Replace the encryption key

```
KIBANA_ENCRYPTION_KEY=577a9b79[redacted]8bfb4094cb
```

---

### Start Elastic Stack

![screenshot-elastic-stack](screenshots/image1.png)

```
soc-lab ❯ cd scripts/
scripts ❯ ls
01-start-elastic-stack.sh
scripts ❯ chmod +x 01-start-elastic-stack.sh
scripts ❯ ./01-start-elastic-stack.sh
```

Once pulled, and if no errors are encountered

```
[+] Running 4/4
 ✔ Network docker_elastic            Created                                                                                                                            0.6s 
 ✔ Volume docker_elasticsearch_data  Created                                                                                                                            0.1s 
 ✔ Container elasticsearch           Started                                                                                                                           10.9s 
 ✔ Container kibana                  Started                                                                                                                            3.5s 

[+] Current container status:
NAME            IMAGE                                                 COMMAND                  SERVICE         CREATED          STATUS         PORTS
elasticsearch   docker.elastic.co/elasticsearch/elasticsearch:9.5.6   "/bin/tini -- /usr/l…"   elasticsearch   12 seconds ago   Up 2 seconds   100.90.48.99:9200->9200/tcp, 9300/tcp
kibana          docker.elastic.co/kibana/kibana:9.5.6                 "/bin/tini -- /usr/l…"   kibana          4 seconds ago    Up 1 second    100.90.48.99:5601->5601/tcp
```
---

### Configure Kibana System Account

```
cd ~/soc-lab/docker

docker ❯ ls
docker-compose.yml
docker ❯ source .env
```

In order to make a new user kibana_system and then reset its password, you must add that user and set new password.

command is: 
`docker exec -it elasticsearch /usr/share/elasticsearch/bin/elasticsearch-reset-password -u [username] -i`
- Here I used kibana_system as my username

```
docker ❯ docker exec -it elasticsearch \
>   /usr/share/elasticsearch/bin/elasticsearch-reset-password \
>   -u kibana_system -i

WARNING: Owner of file [/usr/share/elasticsearch/config/users] used to be [root], but now is [elasticsearch]
WARNING: Owner of file [/usr/share/elasticsearch/config/users_roles] used to be [root], but now is [elasticsearch]
This tool will reset the password of the [kibana_system] user.
You will be prompted to enter the password.
Please confirm that you would like to continue [y/N]y


Enter password for [kibana_system]: 
Re-enter password for [kibana_system]: 
Password for the [kibana_system] user successfully reset.
```

- Replace the newly created kibana password with the one in your .env file

- Visit http://[server-ip]:9200 
- Put in my newly created username and password and I see this

![auth-success](screenshots/image2.png)

---

### Kibana is now runningFLEET_SERVER_SERVICE_TOKEN=GENERATE_IN_KIBANA
FLEET_SERVER_POLICY_ID=fleet-server-policy

At http://[server-ip]:5601 Kibana greets us.
- Logged in using the elastic superuser, that is username as `elastic` and elastic_password from my env

![alt text](screenshots/image3.png)

---

### Add fleet server

![alt text](screenshots/image4.png)

![alt text](screenshots/image5.png)

Instead of running this command, go to env and add the policy id described and token value

![alt text](screenshots/image6.png)

Changed Fleet > settings > Output > IP address to tailscale IP instead of 127.0.0.1

![alt text](screenshots/image7.png)

Added a new output which is for docker-internal 

![alt text](screenshots/image8.png)

Then assign the Docker-internal output to Fleet Server

Fleet > Agent Policies > fleet-server-policy

Change Output to docker-internal

Change Output For agent Monitoring to docker-internal

![alt text](screenshots/image9.png)

![alt text](screenshots/image10.png)

```
docker ❯ docker compose config --quiet
docker ❯ docker compose up -d fleet-server
[+] Running 3/3
 ✔ Container 70e9288e8ecc_elasticsearch  Running                                                                                                                        0.0s 
 ✔ Container kibana                      Running                                                                                                                        0.0s 
 ✔ Container fleet-server                Started                                                                                                                        2.2s 
docker ❯ docker compose ps
NAME                         IMAGE                                                 COMMAND                  SERVICE         CREATED          STATUS          PORTS
70e9288e8ecc_elasticsearch   docker.elastic.co/elasticsearch/elasticsearch:9.5.6   "/bin/tini -- /usr/l…"   elasticsearch   35 minutes ago   Up 34 minutes   0.0.0.0:9200->9200/tcp, [::]:9200->9200/tcp, 9300/tcp
fleet-server                 docker.elastic.co/elastic-agent/elastic-agent:9.5.6   "/usr/bin/tini -- /u…"   fleet-server    10 seconds ago   Up 7 seconds    0.0.0.0:8220->8220/tcp, [::]:8220->8220/tcp
kibana                       docker.elastic.co/kibana/kibana:9.5.6                 "/bin/tini -- /usr/l…"   kibana          34 minutes ago   Up 34 minutes   0.0.0.0:5601->5601/tcp, [::]:5601->5601/tcp
```

The fleet server is up. 

```
docker ❯ curl -k https://100.90.48.99:8220/api/status
{"name":"fleet-server","status":"HEALTHY"}
```

Installed tailscale on all the windows PCs I needed 
![alt text](screenshots/image11.png)

Once I have installed tailscale, I will configure a new Windows Endpoint policy
Go to Fleet>Agent Policies>Fleet server Policy> New policy
Add Windows Endpoint policy

![alt text](screenshots/image12.png)

Go to Fleet> Agent policies> Windows Endpoint Policy
I already see a system integration, I will just edit it, if you do not see one, Add integration > system

![alt text](screenshots/image13.png)

Edit settings such that only windows event logs and metrics from systems instances are selected

![alt text](screenshots/image14.png)

Go to Fleet > Agents > Add Agent 
Use `windows-endpoint-policy` as the fleet

![alt text](screenshots/image15.png)

Kibana gives windows powershell command, execute as Administrator on the windows system

![alt text](screenshots/image16.png)

![alt text](screenshots/image17.png)

if it gives error, add --insecure to the command

![alt text](screenshots/image18.png)

![alt text](screenshots/image19.png)

```
PS C:\Windows\system32\elastic-agent-9.5.7-windows-x86_64> & "C:\Program Files\Elastic\Agent\elastic-agent.exe" status
┌─ fleet
│  └─ status: (HEALTHY) Connected
└─ elastic-agent
   └─ status: (HEALTHY) Running
```

And Finally I got the logs

![alt text](screenshots/image20.png)
