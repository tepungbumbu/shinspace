# Webnest — needs Node 22.5+ (the built-in node:sqlite module)
FROM node:22-alpine AS build
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci
COPY . .
# a throwaway folder so `next build` never seeds a real database into the image
ENV NEXT_TELEMETRY_DISABLED=1 SHINSPACE_DATA=/tmp/build-data
RUN npm run build

FROM node:22-alpine
WORKDIR /app
ENV NODE_ENV=production NEXT_TELEMETRY_DISABLED=1 PORT=3000 SHINSPACE_DATA=/data
COPY --from=build /app ./
# the database lives in a volume so it survives rebuilds
RUN mkdir -p /data && chown -R node:node /data /app/.next
USER node
VOLUME /data
EXPOSE 3000
HEALTHCHECK --interval=30s --timeout=5s --start-period=20s \
  CMD node -e "fetch('http://127.0.0.1:'+process.env.PORT+'/login').then(r=>process.exit(r.ok?0:1),()=>process.exit(1))"
CMD ["npm", "start"]
