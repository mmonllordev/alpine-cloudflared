FROM cloudflare/cloudflared:latest AS cf
FROM alpine:3.23
COPY --from=cf /usr/local/bin/cloudflared /usr/local/bin/cloudflared
ENV TUNNEL_URL=http://localhost:8080
ENTRYPOINT ["cloudflared", "--no-autoupdate"]
CMD ["tunnel"]
