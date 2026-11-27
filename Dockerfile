FROM alpine:3.20
RUN apk add --no-cache curl unzip
RUN curl -sL -o /x.zip https://github.com/XTLS/Xray-core/releases/latest/download/Xray-linux-64.zip && unzip -q /x.zip -d /x && chmod +x /x/xray
COPY entry.sh /entry.sh
CMD ["sh", "/entry.sh"]
