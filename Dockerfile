FROM python:3.10-slim AS base

FROM base AS install
COPY ./src/requirements.txt /src/requirements.txt
WORKDIR /src
# scikit-survival and ecos publish no Linux arm64 wheels, so pip compiles them there.
# The compilers are needed only for this step and are removed in the same layer.
RUN apt-get update \
    && apt-get install -y --no-install-recommends gcc g++ \
    && python -m pip install --no-cache-dir -r requirements.txt \
    && apt-get purge -y --auto-remove gcc g++ \
    && rm -rf /var/lib/apt/lists/*

FROM install AS build
COPY ./src /src
COPY ./app /app

FROM build AS final
COPY --from=build /src /src
COPY --from=build /app /app
WORKDIR /app
ENV DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=1
ENV ASPNETCORE_hostBuilder:reloadConfigOnChange=false
ENV UNITE_COMMAND="python"
ENV UNITE_COMMAND_ARGUMENTS="-u app.py {data}/{proc}"
ENV UNITE_SOURCE_PATH="/src"
ENV UNITE_DATA_PATH="/mnt/data"
ENV UNITE_PROCESS_LIMIT="10"
EXPOSE 80
CMD ["/app/commands", "--urls", "http://0.0.0.0:80"]
