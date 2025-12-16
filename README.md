# Voice Platform - Modular Architecture

This is the refactored version of the restaurant AI voice assistant, organized into a clean, modular structure.

## Structure Overview

```
voice_platform/
├── __init__.py             # Package initialization
├── main.py                  # Entry point
├── global_data.py           # Static constants and enums
│
├── api/                     # API layer
│   ├── middleware/         # Auth, error handling, rate limiting
│   └── routes/             # API endpoints
│
├── core/                    # Core interfaces and exceptions
│   ├── interfaces.py       # Protocol definitions
│   ├── exceptions.py       # Custom exceptions
│   └── dependencies.py     # Dependency injection
│
├── llms/                    # LLM services (organized by transformation)
│   ├── STT/                # Speech-to-Text
│   │   └── stt_service.py
│   ├── TTT/                # Text-to-Text
│   │   ├── ttt_service.py
│   │   └── prompt_service.py
│   └── TTS/                # Text-to-Speech
│       └── tts_service.py
│
├── repos/                   # Data access layer
│   ├── entities/           # Domain entities
│   │   └── order_entity.py
│   ├── schemas/            # Pydantic schemas
│   ├── json_repo.py        # JSON repository
│   └── mongo_repo.py       # MongoDB repository
│
├── services/                # Business logic services
│   ├── infrastructure/     # Foundational runtime support
│   │   ├── config_service.py
│   │   ├── logger_service.py
│   │   ├── metrics_service.py
│   │   ├── audio_processor.py
│   │   └── vad_service.py
│   ├── business/           # Domain-specific logic
│   │   ├── policy_service.py
│   │   ├── action_service.py
│   │   └── entity_service.py
│   ├── flows/              # Flow orchestrators
│   │   ├── stt_flow.py
│   │   ├── ttt_flow.py
│   │   └── tts_flow.py
│   ├── receptionist/       # Receptionist services
│   │   ├── dialog_manager.py
│   │   ├── intent_service.py
│   │   └── handoff_service.py
│   ├── platform/           # Platform services
│   │   ├── auth_service.py
│   │   ├── cache_service.py
│   │   ├── notification_service.py
│   │   └── validation_service.py
│   └── integrations/       # External integrations
│       ├── telephony/
│       ├── calendar/
│       ├── crm/
│       ├── ticketing/
│       └── messaging/
│
├── utility/                 # Utility services
│   ├── helper_service.py
│   ├── memory_service.py
│   ├── rate_limiter.py
│   └── lang_detect_service.py
│
├── tests/                   # Test suite
├── docs/                    # Comprehensive documentation
├── prompts/                 # Prompt templates
└── data/                    # Data files
```

## Quick Start

### ⭐ Easiest Way: Auto Setup & Run

```bash
# Automatically sets up environment AND runs the application
python run.py
```

**OR on Windows:**
```batch
run.bat
```

This will detect your hardware, create the environment if needed, and run the application.

---

### Manual Setup (Alternative)

1. **Set up conda environment:**
   ```bash
   # Automatic hardware detection and setup
   python env/setup_env.py
   
   # Or manually for RTX 3080
   conda env create -f env/gpu3080_env.yml
   conda activate voice_assistant_gpu3080
   ```
   
   See [Environment Setup Guide](env/README.md) for details.

2. **Set up required files** (see [File Structure Guide](docs/guides/FILE_STRUCTURE.md) for details):
   - Create `data/` folder in project root
   - Place `restaurant_data.json` in `data/` folder (`AI_voice_assistent_final/data/`)
   - Create `data/saved_voices/` directory
   - Place your voice clone file (`refe2.wav`) in `data/saved_voices/`

3. **Activate environment and run:**
   ```bash
   # Activate the environment (based on your hardware)
   conda activate voice_assistant_gpu3080  # or voice_assistant_gpu5080 or voice_assistant_cpu
   
   # Run the application
   voice-platform
   # OR
   python -m voice_platform.main
   # OR
   cd voice_platform && python main.py
   ```
   
   See [Running the Application Guide](docs/guides/RUNNING_THE_APPLICATION.md) for complete instructions.
   
   Or from project root:
   ```bash
   python -m voice_platform.main
   ```

## File Locations

- **`restaurant_data.json`**: Data folder (`AI_voice_assistent_final/data/restaurant_data.json`)
- **Voice clone file**: `data/saved_voices/refe2.wav` (relative to project root)
- **Orders**: Auto-saved to `orders/orders_history.json` (project root)
- **Logs**: Auto-saved to `logs/assistant.log` (project root)

See [File Structure Guide](docs/guides/FILE_STRUCTURE.md) for complete file structure details.

## Documentation

All documentation is organized in the `docs/` folder:

- **[Guides](docs/guides/)** - User guides and how-to documentation
- **[Reference](docs/reference/)** - Reference documentation and reviews
- **[Configuration](docs/configuration/)** - Configuration guides
- **[Development](docs/development/)** - Development and refactoring docs

See [Documentation Index](docs/README.md) for complete documentation structure.

## Key Components

### Infrastructure Services (`services/infrastructure/`)

- **config_service.py**: Runtime configuration (devices, models, audio settings)
- **logger_service.py**: Logging setup and conversation logging
- **metrics_service.py**: Metrics collection and reporting
- **audio_processor.py**: Audio recording with silence detection
- **vad_service.py**: Voice Activity Detection using Silero VAD

### Business Services (`services/business/`)

- **policy_service.py**: Business rules (hours, availability, LLM blocking)
- **action_service.py**: Order finalization and actions
- **entity_service.py**: 
  - Fuzzy matching for dish names
  - Quantity extraction
  - Phonetic corrections
  - Multi-dish detection

### Receptionist Services (`services/receptionist/`)

- **dialog_manager.py**: Main conversation handler
- **intent_service.py**: Intent detection and classification
- **handoff_service.py**: Human handoff coordination

### Utility Services (`utility/`)

- **helper_service.py**: Utility functions (IDs, timestamps, JSON, errors)
- **memory_service.py**: Session/message orchestration
- **rate_limiter.py**: Rate limiting enforcement
- **lang_detect_service.py**: Language detection

### LLM Services

- **stt_service.py**: Whisper-based speech-to-text
- **ttt_service.py**: TinyLlama-based text generation
- **tts_service.py**: XTTS v2 text-to-speech

### Data Layer

- **json_repo.py**: Loads and manages restaurant menu data
- **order_entity.py**: Order management (add, remove, update, clear)

## Migration from assistant_final.py

All functionality has been preserved. The main changes:

1. **Modular structure**: Code is now organized by responsibility
2. **Dependency injection**: Services are initialized and passed to dependents
3. **Separation of concerns**: Each module has a single responsibility
4. **Better testability**: Each service can be tested independently

See [Refactoring Summary](docs/development/REFACTORING_SUMMARY.md) for detailed mapping of original code to new structure.

## Configuration

Edit `services/infrastructure/config_service.py` to adjust:
- Device settings (CPU/GPU)
- Model paths
- Audio device IDs
- Sample rates

Static constants are in `global_data.py`.

## Adding New Features

1. **Infrastructure service**: Add to `services/infrastructure/`
2. **Business service**: Add to `services/business/`
3. **Flow orchestrator**: Add to `services/flows/`
4. **Receptionist feature**: Add to `services/receptionist/`
5. **Platform service**: Add to `services/platform/`
6. **Utility function**: Add to `utility/`
7. **New LLM service**: Add to appropriate `llms/{STT|TTT|TTS}/`
8. **New data source**: Add to `repos/`
9. **New API endpoint**: Add to `api/routes/`
10. **External integration**: Add to `services/integrations/{category}/`

## Notes

- The application maintains backward compatibility with the original functionality
- All imports use relative paths within the voice_platform package
- The main loop is in `main.py` and orchestrates all flows

