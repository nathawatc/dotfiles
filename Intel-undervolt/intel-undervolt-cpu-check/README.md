# Disable Intel-undervolt disable automatically when the CPU changes

1.**Create Detection Script** at `/usr/local/bin/intel-undervolt-cpu-check`

2.**Make it Executable** chmod +x at `/usr/local/bin/intel-undervolt-cpu-check`

3.**Create Systemd Service** at /etc/systemd/system/intel-undervolt-cpu-check.service

4.**Enable the Service**

```bash
sudo systemctl enable intel-undervolt-cpu-check.service
sudo systemctl start intel-undervolt-cpu-check.service
```

## **How It Works**

- The first time it runs, it **saves your CPU model**.
- On future boots, it **checks if the CPU has changed**.
  - If the CPU **is different**, it **disables undervolting**.
  - If the CPU **is the same**, it **applies undervolting**.
- It automatically runs on startup.
