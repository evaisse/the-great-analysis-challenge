FROM ghcr.io/evaisse/tgac-blood-toolchain:latest

COPY . .

ENV BLOOD_CACHE_DIR=/tmp/blood-cache
RUN blood build -o chess && rm -rf "${BLOOD_CACHE_DIR}"

LABEL org.chess.language="blood"
LABEL org.chess.version="0.0.26"
LABEL org.chess.author="Blood Implementation"
LABEL org.chess.features="perft,fen,ai,castling,en_passant,promotion,pgn,uci,chess960"
LABEL org.chess.max_ai_depth=5
LABEL org.chess.estimated_perft4_ms=32
LABEL org.chess.source_exts=".blood"
LABEL org.chess.build="blood build -o chess"
LABEL org.chess.test="blood test"
LABEL org.chess.analyze="blood check && blood lint"
LABEL org.chess.run="./chess"
LABEL org.chess.bugit="if [ -f .bugit/main.blood.bak ]; then echo 'bugit already active for blood'; else mkdir -p .bugit && cp src/main.blood .bugit/main.blood.bak && printf '\n)\n' >> src/main.blood; fi"
LABEL org.chess.fix="if [ -f .bugit/main.blood.bak ]; then mv .bugit/main.blood.bak src/main.blood && rmdir .bugit 2>/dev/null || true; else echo 'no blood bugit backup to restore'; fi"

CMD ["./chess"]
