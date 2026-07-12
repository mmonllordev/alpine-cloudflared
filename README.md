# alpine-cloudflared

Minimal Alpine-based [cloudflared](https://github.com/cloudflare/cloudflared) image **with a shell**, so it can run **Cloudflare Tunnels** on **EasyPanel / Docker Swarm** to expose *any* local service.

## Why this exists

When EasyPanel starts a service, it runs the configured command wrapped in `/bin/sh -c "..."`. The official `cloudflare/cloudflared` image is *distroless* — it does not ship `/bin/sh` — so the container never starts and fails with:

```
exec: "/bin/sh": stat /bin/sh: no such file or directory
```

This image takes the **official cloudflared binary** and puts it on top of `alpine`, which provides a shell. That's the only change: the binary is still Cloudflare's official one (no third parties), it just now works with the way EasyPanel launches commands.

## Dockerfile

```dockerfile
FROM cloudflare/cloudflared:latest AS cf
FROM alpine:3.23
COPY --from=cf /usr/local/bin/cloudflared /usr/local/bin/cloudflared
ENV TUNNEL_URL=http://localhost:8080
ENTRYPOINT ["cloudflared", "--no-autoupdate"]
CMD ["tunnel"]
```

The default command runs a **quick tunnel** whose target comes from the `TUNNEL_URL` environment variable, so nothing about your own setup is baked into the image. For a **named tunnel** you override the command with `tunnel run` and pass a `TUNNEL_TOKEN` instead (see below).

## Usage on EasyPanel

Create an **App** service → **Source** → **GitHub** → this repository, then pick one of the two modes.

### Option A — Quick tunnel (temporary URL, no domain needed)

1. Leave the **Command** field (Advanced) **empty**.
2. Add an environment variable pointing to the service you want to expose:
   ```
   TUNNEL_URL=http://<project>_<service>:<port>
   ```
   (EasyPanel's internal hostname follows the `<project>_<service>` convention.)
3. **Deploy**. The public `https://xxxx.trycloudflare.com` URL appears in the service **Logs**.

> The quick tunnel URL is **random and changes on every restart** — good for testing, not for anything permanent.

### Option B — Named tunnel with token (stable URL, your own domain)

1. In **Cloudflare Zero Trust → Networks → Tunnels**, create a tunnel and copy its **token** (`eyJ...`).
2. Set the **Command** field (Advanced) to:
   ```
   cloudflared --no-autoupdate tunnel run
   ```
3. Add the token as an environment variable:
   ```
   TUNNEL_TOKEN=eyJ...
   ```
4. In the tunnel's **Public Hostname**, route your domain to the internal service, e.g. `http://<project>_<service>:<port>`.
5. **Deploy**. The URL is stable and served on your own domain.

## Standalone usage (without EasyPanel)

Quick tunnel:

```bash
docker build -t alpine-cloudflared .
docker run -d --restart unless-stopped --name cloudflared \
  -e TUNNEL_URL=http://your-service:8080 \
  alpine-cloudflared
docker logs cloudflared 2>&1 | grep trycloudflare
```

Named tunnel with token:

```bash
docker run -d --restart unless-stopped --name cloudflared \
  -e TUNNEL_TOKEN=eyJ... \
  alpine-cloudflared tunnel run
```

## Notes

- A quick tunnel URL (`--url` / `TUNNEL_URL`) is random and changes on every restart. Use a named tunnel with `TUNNEL_TOKEN` and your own domain for a stable URL.
- Pin specific versions (the Alpine tag and a cloudflared release) if you want reproducible builds.
```
