FROM ghcr.io/cirruslabs/flutter:stable

WORKDIR /app

COPY . .

RUN flutter pub get

ENTRYPOINT ["flutter", "build", "apk", "--release"]
