FROM golang:1.25-alpine AS build
WORKDIR /src
COPY . .
RUN go mod download && CGO_ENABLED=0 go build -o /api ./cmd/api
FROM alpine:3.22
RUN adduser -D -u 10001 engfun
COPY --from=build /api /api
USER engfun
EXPOSE 8080
ENTRYPOINT ["/api"]
