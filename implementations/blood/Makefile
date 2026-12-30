.PHONY: all build test analyze clean docker-build docker-test help bugit fix

all: build

build:
	blood build -o chess

test:
	blood test
	@echo "Running basic functionality test..."
	@printf "new\nmove e2e4\nmove e7e5\nexport\nquit\n" | ./chess | grep "FEN: " | tail -1 | grep -q "rnbqkbnr/pppp1ppp/8/4p3/4P3/8/PPPP1PPP/RNBQKBNR w KQkq e6 0 2" && echo "Basic test passed" || (echo "Basic test failed" && exit 1)

analyze:
	blood check && blood lint

clean:
	rm -f chess chess-* *.out *.o

docker-build:
	docker build -t chess-blood .

docker-test: docker-build
	@echo "Testing Blood implementation in Docker..."
	docker run --network none --rm -i chess-blood sh -c "printf 'new\nmove e2e4\nmove e7e5\nexport\nquit\n' | ./chess"

bugit:
	../../workflow error-analysis bugit --impl .

fix:
	../../workflow error-analysis fix --impl .

help:
	@echo "Available targets:"
	@echo "  make              - Build the Blood chess engine"
	@echo "  make test         - Run unit and smoke tests"
	@echo "  make analyze      - Run blood check and blood lint"
	@echo "  make clean        - Remove compiled artifacts"
	@echo "  make docker-build - Build Docker image"
	@echo "  make docker-test  - Test in Docker"
	@echo "  make bugit        - Inject reproducible analyzer bug"
	@echo "  make fix          - Restore injected analyzer bug"
