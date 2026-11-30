LibreTranslate - local Docker Compose setup with API key
Source: https://hub.docker.com/r/libretranslate/libretranslate

1. Start the stack
   docker compose up -d

2. Example docker-compose.yml

version: "3.8"

services:
  libretranslate:
    image: libretranslate/libretranslate:latest
    container_name: libretranslate
    restart: unless-stopped
    ports:
      - "5000:5000"
    environment:
      - LT_API_KEYS=true
      # Optional: custom path for the API keys database inside the container
      # - LT_API_KEYS_DB_PATH=/app/db/api_keys.db
    volumes:
      # Persist API keys database
      - libretranslate_api_keys:/app/db

      # Persist downloaded translation models
      - libretranslate_models:/home/libretranslate/.local:rw

volumes:
  libretranslate_api_keys:
  libretranslate_models:

3. Create an API key
   docker exec -it libretranslate ltmanage keys add 120

4. List existing keys
   docker exec -it libretranslate ltmanage keys

5. Remove an API key
   docker exec -it libretranslate ltmanage keys remove <api-key>

6. Test a translation request
   curl -X POST http://localhost:5000/translate \
     -H "Content-Type: application/json" \
     -d '{
       "q": "Hello world",
       "source": "en",
       "target": "fr",
       "api_key": "lt-xxxx..."
     }'

7. Re-download models if needed (option 2)
   Stop the stack, remove the models volume, then start again:

   docker compose down
   docker volume rm <project_name>_libretranslate_models
   docker compose up -d

Notes:
- LT_API_KEYS=true enables API key support.
- /app/db stores the local API keys database.
- /home/libretranslate/.local stores downloaded language models.
- The models volume avoids re-downloading models after container restart.
- Removing the models volume forces LibreTranslate to download the models again on next start.
- LibreTranslate documentation also shows the remove command as: ltmanage keys remove <api-key>
