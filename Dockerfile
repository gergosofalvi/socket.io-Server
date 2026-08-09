FROM node:24.18.0-alpine

LABEL org.opencontainers.image.source=https://github.com/gergosofalvi/socket.io-Server

WORKDIR /app

COPY package*.json ./
RUN npm install --omit=dev

COPY . .

RUN mkdir -p logs

EXPOSE 3155

# pm2-runtime keeps the container alive and forwards signals (use this in Docker, not plain pm2)
CMD ["npx", "pm2-runtime", "ecosystem.config.cjs"]
