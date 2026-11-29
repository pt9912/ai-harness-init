package gen

import "strings"

// DefaultCppVersion ist der gepinnte Default des C++-Skeletts — der **ubuntu-Base-Tag**
// (nicht eine Compiler-Version): er bestimmt die apt-Toolchain (g++, cmake, clang-tidy).
// „Version" heisst je Sprache etwas anderes (go: Go-Version; cpp: ubuntu-Tag); das Profil
// interpretiert sie, der Aufrufer faedelt sie generisch (SKEL_CPP_VERSION). TAG-gepinnt,
// kein floating (LH-QA-02), aber bewusst OHNE Digest, damit der Knopf wirkt.
const DefaultCppVersion = "26.04"

// cppProfile ist das C++-SKELETT fuer die gegebene ubuntu-Version (ADR-0003 Docker-only):
// die Gates sind Dockerfile-Stages (build/test/lint); dazu ein CMake-Projekt, ein baubares
// src/main.cpp, ein NETZLOSER assert-freier Test (kein externes Framework — LH-QA-03) und
// eine .clang-tidy. An realen Harness-C++-Repos (cmake-xray, b-cad) geeicht. Das
// Code-Gate-Fragment (harness/mk/<modul>.mk) kommt wie bei go aus gen.CodeGateFragment;
// das Skelett selbst ist ortsunabhaengig. Statisch/deterministisch (LH-QA-02): gleiche
// version -> byte-identische Ausgabe.
func cppProfile(version, arch string) map[string]string {
	return composeSkeleton(cppScaffolding, cppRole, version, arch)
}

// cppScaffolding — die arch-INVARIANTE C++-Bau-/Toolchain-Gerueestung: das
// CMake-Projekt (die Gate-Stages), die Lint-Config und das Dockerfile. Immer praesent,
// unabhaengig vom Arch-Layout.
func cppScaffolding(version string) map[string]string {
	return map[string]string{
		"CMakeLists.txt": cppCMakeLists,
		".clang-tidy":    cppClangTidy,
		"Dockerfile":     renderCpp(cppDockerfileTmpl, version),
	}
}

// cppRole rendert eine Code-Rolle als C++-Datei(en). Entry-Point -> src/main.cpp;
// die Test-Rolle traegt den netzlosen CTest-Satz unter tests/ (ADR-0008: Tests folgen
// dem Code-Layout, nicht der Gerueestung). hexSlice (slice-053, ADR-0009): die vier
// Schicht-Rollen + der Composition Root rendern in die kanonischen Verzeichnisse
// (src/hexagon/{domain,application}, src/adapters/{driving,driven}, src/main.cpp).
//
// Die Schichten sind HEADER-ONLY, und das ist eine Design-Entscheidung, keine
// Bequemlichkeit: die arch-invariante CMakeLists uebersetzt genau eine
// Uebersetzungseinheit (add_executable(app src/main.cpp)). Eine .cpp-Schicht-Datei, die
// dort nicht gelistet ist, waere still tot — der Build bliebe gruen ueber einer Teilmenge
// (die slice-024-Klasse). Normativ steht das Layout in spec/architecture.md; ob Build und
// Lint die Schichten wirklich erreichen, sagen die Zaehne in harness/tools/full-smoke.sh,
// nicht dieser Kommentar.
//
// Der Composition Root traegt zusaetzlich tests/, weil die Gerueestung
// add_subdirectory(tests) arch-INVARIANT ausfuehrt: ohne tests/ scheiterte schon das
// CMake-Configure. Er ist die Stelle, an der in C++ verdrahtet wird — auch die Tests.
// Eine nicht unterstuetzte Rolle -> nil.
func cppRole(r codeRole) map[string]string {
	switch r {
	case roleEntrypoint:
		return map[string]string{"src/main.cpp": cppMain}
	case roleTest:
		return map[string]string{
			"tests/CMakeLists.txt": cppTestCMakeLists,
			"tests/test_main.cpp":  cppTest,
		}
	case roleDomain:
		return map[string]string{"src/hexagon/domain/example/greeting.hpp": cppHexDomain}
	case rolePorts:
		return map[string]string{
			"src/hexagon/application/example/greet/ports/inbound/greet.hpp":          cppHexInboundPort,
			"src/hexagon/application/example/greet/ports/outbound/notifier.hpp":      cppHexSlicePort,
			"src/hexagon/application/example/ports/outbound/greeting_repository.hpp": cppHexAreaPort,
		}
	case roleAppSlice:
		return map[string]string{
			"src/hexagon/application/example/greet/handler.hpp": cppHexHandler,
		}
	case roleAdapters:
		return map[string]string{
			"src/adapters/driving/cli/example/cli.hpp":            cppHexDrivingCLI,
			"src/adapters/driven/memory/example/repository.hpp": cppHexDrivenRepo,
			"src/adapters/driven/notify/stdout.hpp":             cppHexDrivenNotify,
		}
	case roleCompositionRoot:
		return map[string]string{
			"src/main.cpp":         cppHexMain,
			"tests/CMakeLists.txt": cppHexTestCMakeLists,
			"tests/test_greet.cpp": cppHexTest,
		}
	}
	return nil
}

// cppFragment liefert das C++-Code-Gate-Fragment (harness/mk/<modul>.mk-Inhalt): am Root
// (context ".") die UNSCOPED Fassung (Targets test/lint/build, `docker build .`), im Subdir
// die MODUL-SCOPED Fassung (test-<modul> …, `docker build <context>`, kollisionsfrei im
// Mono-Repo). Jedes `docker build --target <stage>` referenziert eine gleichnamige
// Dockerfile-Stage (test/lint/build) — kein halluziniertes Gate (LH-QA-01),
// TestCodeGateFragment_TargetsMatchStages haelt die Kopplung fest.
func cppFragment(modul, context, version string) string {
	if context == "." {
		return renderCpp(cppMkFragmentTmpl, version)
	}
	return renderCppScoped(cppScopedMkFragmentTmpl, modul, context, version)
}

// cppFragmentMixed liefert die gemischte Root-Fassung des C++-Code-Gate-Fragments: ein
// zweites Sprach-Fragment liegt am Root (harness/mk/<andere>.mk), darum tragen die
// unscoped Ziele test/lint/build hier nur Praezedenz-Erweiterungen ohne eigenes Rezept
// (cppMixedMkFragmentTmpl) — make haengt die Praezedenz-Listen zusammen.
func cppFragmentMixed(modul, context, version string) string {
	return renderCppScoped(cppMixedMkFragmentTmpl, modul, context, version)
}

// renderCpp setzt die ubuntu-Version in ein cpp-Template ein ({{CXX_VERSION}}). Eigener
// Renderer, weil cpp nur EINEN Versions-Platzhalter hat (kein golangci-Pin wie go).
func renderCpp(tmpl, version string) string {
	return strings.ReplaceAll(tmpl, "{{CXX_VERSION}}", version)
}

// renderCppScoped setzt Modul-Name, Build-Kontext + Version in das modul-scoped Fragment ein.
func renderCppScoped(tmpl, modul, context, version string) string {
	return strings.NewReplacer(
		"{{MODULE}}", modul,
		"{{CONTEXT}}", context,
		"{{CXX_VERSION}}", version,
	).Replace(tmpl)
}

const cppMain = `// Command app — vom ai-harness-init generiertes C++-Skelett.
#include <iostream>

int main() {
    std::cout << "Hallo vom generierten ai-harness-init-Skelett." << '\n';
    return 0;
}
`

// cppTest — minimaler NETZLOSER Test (kein doctest/FetchContent, LH-QA-03): eine explizite
// Pruefung + Exit-Code (kein assert, damit er auch unter NDEBUG greift). Er laeuft im Ziel
// ueber die Toolchain und CTest.
const cppTest = `// Minimaler netzloser Test (kein externes Framework) — belegt Build + CTest-Lauf.
#include <cstdlib>

namespace {
int add(int a, int b) { return a + b; }
}  // namespace

int main() {
    if (add(2, 3) != 5) {
        return EXIT_FAILURE;
    }
    return EXIT_SUCCESS;
}
`

// --- hexSlice-Schichten (slice-053, ADR-0009) -------------------------------------
//
// Inward-only, mit der sprach-bedingten Abweichung, die spec/architecture.md §5 setzt:
// C++ erfuellt einen Port durch Vererbung, includiert ihn also — daher die
// `driven_adapters -> ports_outbound`-Kante, die die Go-Fassung nicht hat. Durchgesetzt
// wird das von TestArchGateConfig_CppAllowsAdapterToPorts, nicht von diesem Kommentar.

// cppHexDomain — Domain-Schicht: importiert nur die Standardbibliothek, nie eine
// andere Schicht. Die Invariante (nicht-leere Nachricht) lebt hier.
const cppHexDomain = `// Domain-Schicht des generierten hexSlice-Skeletts: importiert nur sich selbst.
#ifndef HEXAGON_DOMAIN_EXAMPLE_GREETING_HPP
#define HEXAGON_DOMAIN_EXAMPLE_GREETING_HPP

#include <optional>
#include <string>

namespace hexagon::domain::example {

// Greeting ist ein Domain-Value-Object mit nicht-leerer Nachricht.
class Greeting {
  public:
    // make erzwingt die Domain-Invariante: eine leere Nachricht ergibt kein Greeting.
    static std::optional<Greeting> make(std::string message) {
        if (message.empty()) {
            return std::nullopt;
        }
        return Greeting{std::move(message)};
    }

    [[nodiscard]] const std::string& message() const { return message_; }

  private:
    explicit Greeting(std::string message) : message_(std::move(message)) {}

    std::string message_;
};

}  // namespace hexagon::domain::example

#endif  // HEXAGON_DOMAIN_EXAMPLE_GREETING_HPP
`

// cppHexAreaPort — Business-Area-Port: importiert nur die Domain.
const cppHexAreaPort = `// Port-Schicht (Business-Area der example-Area): importiert nur die Domain.
#ifndef HEXAGON_APPLICATION_EXAMPLE_PORTS_OUTBOUND_GREETING_REPOSITORY_HPP
#define HEXAGON_APPLICATION_EXAMPLE_PORTS_OUTBOUND_GREETING_REPOSITORY_HPP

#include "src/hexagon/domain/example/greeting.hpp"

namespace hexagon::application::example::ports::outbound {

// GreetingRepository persistiert Greetings (Outbound-Port; ein Adapter ERBT von ihm und
// verdrahtet wird im Composition Root).
class GreetingRepository {
  public:
    virtual ~GreetingRepository() = default;
    virtual bool save(const domain::example::Greeting& greeting) = 0;
};

}  // namespace hexagon::application::example::ports::outbound

#endif  // HEXAGON_APPLICATION_EXAMPLE_PORTS_OUTBOUND_GREETING_REPOSITORY_HPP
`

// cppHexSlicePort — slice-lokaler Port der greet-Use-Case: importiert nur die Domain.
const cppHexSlicePort = `// Port-Schicht (slice-lokal, greet): importiert nur die Domain.
#ifndef HEXAGON_APPLICATION_EXAMPLE_GREET_PORTS_OUTBOUND_NOTIFIER_HPP
#define HEXAGON_APPLICATION_EXAMPLE_GREET_PORTS_OUTBOUND_NOTIFIER_HPP

#include "src/hexagon/domain/example/greeting.hpp"

namespace hexagon::application::example::greet::ports::outbound {

// Notifier annonciert ein Greeting (slice-lokaler Outbound-Port).
class Notifier {
  public:
    virtual ~Notifier() = default;
    virtual bool notify(const domain::example::Greeting& greeting) = 0;
};

}  // namespace hexagon::application::example::greet::ports::outbound

#endif  // HEXAGON_APPLICATION_EXAMPLE_GREET_PORTS_OUTBOUND_NOTIFIER_HPP
`

// cppHexInboundPort — der inbound-Port der greet-Use-Case (Use-Case-Entrypoint): der
// Header traegt Eingabe-Typ und Interface, damit der treibende Adapter am Port haengt
// und nie an der Slice (driving_adapters -> ports_inbound).
const cppHexInboundPort = `// Port-Schicht (inbound, greet): der Vertrag, ueber den die Welt die Use-Case ruft.
// Der Header includiert nichts aus den Schichten — der Vertrag steht in schlichten
// Typen und haelt beide Seiten draussen.
#ifndef HEXAGON_APPLICATION_EXAMPLE_GREET_PORTS_INBOUND_GREET_HPP
#define HEXAGON_APPLICATION_EXAMPLE_GREET_PORTS_INBOUND_GREET_HPP

#include <optional>
#include <string>

namespace hexagon::application::example::greet::ports::inbound {

// Command ist die Eingabe der greet-Use-Case: rohe, adapter-neutrale Daten.
struct Command {
    std::string message;
};

// Greet ist der inbound-Port der greet-Use-Case. Ein driving Adapter ruft ihn;
// der Handler der Slice implementiert ihn.
class Greet {
  public:
    virtual ~Greet() = default;
    virtual std::optional<std::string> handle(const Command& command) const = 0;
};

}  // namespace hexagon::application::example::greet::ports::inbound

#endif  // HEXAGON_APPLICATION_EXAMPLE_GREET_PORTS_INBOUND_GREET_HPP
`

// cppHexHandler — die Use-Case-Slice: app -> domain, app -> ports, NIE app -> adapters.
const cppHexHandler = `// Application-Schicht (Use-Case-Slice greet): app -> domain, app -> ports.
#ifndef HEXAGON_APPLICATION_EXAMPLE_GREET_HANDLER_HPP
#define HEXAGON_APPLICATION_EXAMPLE_GREET_HANDLER_HPP

#include <optional>
#include <string>

#include "src/hexagon/application/example/greet/ports/inbound/greet.hpp"
#include "src/hexagon/application/example/greet/ports/outbound/notifier.hpp"
#include "src/hexagon/application/example/ports/outbound/greeting_repository.hpp"
#include "src/hexagon/domain/example/greeting.hpp"

namespace hexagon::application::example::greet {

// Aliase, weil "ports" hier zweideutig waere: innerhalb dieser Slice loest
// "outbound" auf den SLICE-LOKALEN Port-Namensraum auf, nie auf den der
// Business-Area, und "greetspec" traegt den inbound-Port.
namespace greetspec = hexagon::application::example::greet::ports::inbound;
namespace outbound = hexagon::application::example::greet::ports::outbound;
namespace areaoutbound = hexagon::application::example::ports::outbound;

// Handler fuehrt die greet-Use-Case aus und implementiert den inbound-Port
// (app -> ports_inbound); seine Beduerfnisse traegt er als outbound-Ports.
class Handler final : public greetspec::Greet {
  public:
    Handler(areaoutbound::GreetingRepository& repo, outbound::Notifier& notifier)
        : repo_(repo), notifier_(notifier) {}

    // handle implementiert den inbound-Port: validieren, persistieren, annoncieren;
    // nullopt, wenn die Domain-Invariante oder ein Port fehlschlaegt.
    std::optional<std::string> handle(const greetspec::Command& command) const override {
        auto greeting = domain::example::Greeting::make(command.message);
        if (!greeting.has_value()) {
            return std::nullopt;
        }
        if (!repo_.save(*greeting) || !notifier_.notify(*greeting)) {
            return std::nullopt;
        }
        return greeting->message();
    }

  private:
    areaoutbound::GreetingRepository& repo_;
    outbound::Notifier& notifier_;
};

}  // namespace hexagon::application::example::greet

#endif  // HEXAGON_APPLICATION_EXAMPLE_GREET_HANDLER_HPP
`

// cppHexDrivingCLI — treibender Adapter (driving): er haengt am inbound-Port der
// Use-Case (driving_adapters -> ports_inbound), nie an der Slice selbst.
const cppHexDrivingCLI = `// Adapter-Schicht (driving, CLI): haengt am inbound-Port der Use-Case —
// driving_adapters -> ports_inbound, nie an der Slice.
#ifndef ADAPTERS_DRIVING_CLI_EXAMPLE_CLI_HPP
#define ADAPTERS_DRIVING_CLI_EXAMPLE_CLI_HPP

#include <ostream>
#include <string>

#include "src/hexagon/application/example/greet/ports/inbound/greet.hpp"

namespace adapters::driving::cli::example {

// Runner treibt die greet-Use-Case von der Kommandozeile ueber ihren inbound-Port.
class Runner {
  public:
    Runner(const hexagon::application::example::greet::ports::inbound::Greet& usecase,
           std::ostream& out)
        : usecase_(usecase), out_(out) {}

    // run fuehrt die Use-Case ueber den inbound-Port aus und schreibt das Ergebnis;
    // false bei Fehlschlag.
    bool run(const std::string& message) const {
        auto result = usecase_.handle({message});
        if (!result.has_value()) {
            return false;
        }
        out_ << *result << '\n';
        return true;
    }

  private:
    const hexagon::application::example::greet::ports::inbound::Greet& usecase_;
    std::ostream& out_;
};

}  // namespace adapters::driving::cli::example

#endif  // ADAPTERS_DRIVING_CLI_EXAMPLE_CLI_HPP
`

// cppHexDrivenRepo — getriebener Adapter (driven): ERBT vom Area-Port (driven -> ports,
// die Kante, die die Go-Config nicht braucht) und mappt auf Domain-Objekte.
const cppHexDrivenRepo = `// Adapter-Schicht (driven, in-memory): erfuellt den Area-Port durch VERERBUNG —
// in C++ ist das ein Import (driven -> ports), anders als bei Gos struktureller
// Interface-Erfuellung.
#ifndef ADAPTERS_DRIVEN_MEMORY_EXAMPLE_REPOSITORY_HPP
#define ADAPTERS_DRIVEN_MEMORY_EXAMPLE_REPOSITORY_HPP

#include <string>
#include <vector>

#include "src/hexagon/application/example/ports/outbound/greeting_repository.hpp"
#include "src/hexagon/domain/example/greeting.hpp"

namespace adapters::driven::memory::example {

// Repository haelt Greetings im Speicher (Test-/Start-Adapter, netzlos).
class Repository final : public hexagon::application::example::ports::outbound::GreetingRepository {
  public:
    bool save(const hexagon::domain::example::Greeting& greeting) override {
        saved_.push_back(greeting.message());
        return true;
    }

    [[nodiscard]] const std::vector<std::string>& saved() const { return saved_; }

  private:
    std::vector<std::string> saved_;
};

}  // namespace adapters::driven::memory::example

#endif  // ADAPTERS_DRIVEN_MEMORY_EXAMPLE_REPOSITORY_HPP
`

// cppHexDrivenNotify — getriebener Adapter (driven) auf den slice-lokalen Port.
const cppHexDrivenNotify = `// Adapter-Schicht (driven, stdout): erfuellt den slice-lokalen Notifier-Port.
#ifndef ADAPTERS_DRIVEN_NOTIFY_STDOUT_HPP
#define ADAPTERS_DRIVEN_NOTIFY_STDOUT_HPP

#include <ostream>

#include "src/hexagon/application/example/greet/ports/outbound/notifier.hpp"
#include "src/hexagon/domain/example/greeting.hpp"

namespace adapters::driven::notify {

// Writer annonciert ein Greeting auf einem Ausgabe-Stream.
class Writer final : public hexagon::application::example::greet::ports::outbound::Notifier {
  public:
    explicit Writer(std::ostream& out) : out_(out) {}

    bool notify(const hexagon::domain::example::Greeting& greeting) override {
        out_ << "notify: " << greeting.message() << '\n';
        return out_.good();
    }

  private:
    std::ostream& out_;
};

}  // namespace adapters::driven::notify

#endif  // ADAPTERS_DRIVEN_NOTIFY_STDOUT_HPP
`

// cppHexMain — Composition Root: verdrahtet Adapter, Ports und Use-Case-Slice. Er ist
// die einzige Uebersetzungseinheit des Programms und zieht damit JEDE Schicht in den
// Build (siehe cppRole: header-only ist genau dafuer gewaehlt).
const cppHexMain = `// Command app — vom ai-harness-init generiertes hexSlice-Skelett. Composition Root:
// verdrahtet Adapter, Ports und Use-Case-Slices (a-check-exempt).
#include <iostream>

#include "src/adapters/driving/cli/example/cli.hpp"
#include "src/adapters/driven/memory/example/repository.hpp"
#include "src/adapters/driven/notify/stdout.hpp"
#include "src/hexagon/application/example/greet/handler.hpp"

int main() {
    adapters::driven::memory::example::Repository repo;
    adapters::driven::notify::Writer notifier(std::cout);
    const hexagon::application::example::greet::Handler handler(repo, notifier);
    const adapters::driving::cli::example::Runner runner(handler, std::cout);
    return runner.run("Hallo vom generierten hexSlice-Skelett.") ? 0 : 1;
}
`

// cppHexTest — netzloser CTest-Fall ueber der Use-Case (kein externes Framework,
// LH-QA-03): er prueft die Domain-Invariante UND den Handler-Durchlauf.
const cppHexTest = `// Minimaler netzloser Test (kein externes Framework) ueber der greet-Use-Case.
#include <cstdlib>
#include <sstream>

#include "src/adapters/driven/memory/example/repository.hpp"
#include "src/adapters/driven/notify/stdout.hpp"
#include "src/hexagon/application/example/greet/handler.hpp"
#include "src/hexagon/domain/example/greeting.hpp"

int main() {
    if (hexagon::domain::example::Greeting::make("").has_value()) {
        return EXIT_FAILURE;  // leere Nachricht muss die Domain-Invariante verletzen
    }

    adapters::driven::memory::example::Repository repo;
    std::ostringstream sink;
    adapters::driven::notify::Writer notifier(sink);
    const hexagon::application::example::greet::Handler handler(repo, notifier);

    const auto result = handler.handle({"hi"});
    if (!result.has_value() || *result != "hi") {
        return EXIT_FAILURE;
    }
    if (repo.saved().size() != 1 || repo.saved().front() != "hi") {
        return EXIT_FAILURE;
    }
    return EXIT_SUCCESS;
}
`

// cppHexTestCMakeLists — der Test des hexSlice-Layouts braucht src/ im Include-Pfad
// (die Schicht-Header werden ueber ihren kanonischen Pfad eingebunden).
const cppHexTestCMakeLists = `add_executable(app_test test_greet.cpp)
# Modul-Root, NICHT src/: die Schicht-Header binden einander modul-root-relativ ein
# ("src/hexagon/..."), damit das Architektur-Gate sie aufloest (siehe .a-check.yml).
target_include_directories(app_test PRIVATE ${CMAKE_SOURCE_DIR})
add_test(NAME app_test COMMAND app_test)
`

// cppHexArchConfig — die `.a-check.yml` des hexSlice-C++-Moduls (slice-053, LH-FA-07).
// MODUL-relativ (der Gate-Lauf mountet das Modul-Verzeichnis). Der eine substanzielle
// Unterschied zur Go-Fassung ist die `driven -> ports`-Kante: C++ erfuellt einen Port
// durch VERERBUNG, also mit einem Include — waehrend Go ihn strukturell erfuellt.
const cppHexArchConfig = `# .a-check.yml — Architektur-Gate (HexSlice = hexagonal + vertical slice),
# emittiert von ai-harness-init. Bildet die Schichten des generierten hexSlice-
# Skeletts ab; a-check laeuft netzlos + read-only (make a-check).
#
# Streng dekodiert: ein unbekannter Schluessel ist Exit 2.
#
# Die Schicht-Header binden einander MODUL-ROOT-RELATIV ein ("src/hexagon/…").
# Das ist keine Stilfrage: a-check loest NUR diese Form auf — relative ("../…") und
# praefixlose ("hexagon/…") Includes sind ihm unsichtbar, und das Gate waere dann
# still gruen. Die CMakeLists traegt dafuer den Modul-Root im Include-Pfad.
#
# Die Slice-Globs (.../greet/**) und Port-Globs (.../ports/<richtung>/**) tragen
# bewusst literale Verzeichnis-Praefixe. Nur daran haengen die beiden Vertical-
# Slice-Regeln: lateral-slice (eine Slice importiert keine andere derselben
# Schicht) und port-locality (ein slice-lokaler Port bleibt in seiner Slice).
#
# Der Port-Glob endet an der Richtung, die dieselbe Schicht deklariert
# (…/ports/outbound/**). Erst seit a-check v0.20.0 ist diese Form lebendig:
# portScope schneidet die deklarierte Richtung aus dem Glob-Praefix mit ab —
# zuvor verengte ein Richtungs-Glob den Geltungsbereich auf ".../ports" und
# port-locality meldete bei einem echten Uebergreifen nichts. Behalte jede
# Port-Glob-Endung auf ihrer Richtung.
#
# DIESE DATEI IST DEINE: sie wird beim Re-Bootstrap nicht ueberschrieben, also
# waechst sie nur, wenn du sie pflegst. Zwei Faelle:
#   - Area/Slice UMBENANNT  -> die Globs mitziehen.
#   - Slice HINZUGEFUEGT    -> je einen app-Glob (.../<neue-slice>/**) und, falls
#     sie Ports traegt, je einen ports-Glob (.../<neue-slice>/ports/<richtung>/**)
#     ERGAENZEN. Vergisst du es, faellt der neue Code unter keine Schicht: importiert
#     er eine (Domain/Ports), meldet a-check wrong-direction und faellt — importiert
#     er keine, bleibt er still gruen und ungeprueft.
version: 1

languages:
  cpp: ["**/*.cpp", "**/*.hpp"]

layers:
  domain:
    globs: ["src/hexagon/domain/**"]
    role: domain
  ports_inbound:
    globs:
      - "src/hexagon/application/example/greet/ports/inbound/**"   # use-case-lokal
    role: port
    direction: inbound      # von der Use-Case angeboten; ein driving Adapter ruft ihn
  ports_outbound:
    globs:
      - "src/hexagon/application/example/greet/ports/outbound/**"   # use-case-lokal
      - "src/hexagon/application/example/ports/outbound/**"         # business-area-geteilt
    role: port
    direction: outbound     # von der Use-Case gebraucht; ein driven Adapter erfuellt ihn
  app:
    globs:
      - "src/hexagon/application/example/greet/**"         # Slice: greet
    role: app
  driving_adapters:
    globs: ["src/adapters/driving/**"]
    role: adapter
    direction: driving      # ruft den Anwendungskern
  driven_adapters:
    globs: ["src/adapters/driven/**"]
    role: adapter
    direction: driven       # wird vom Anwendungskern gerufen

# Erlaubte gerichtete Abhaengigkeiten (nur nach innen). Ein Cross-Layer-Import
# ohne passende Kante ist ein Befund (wrong-direction).
edges:
  - {from: app,              to: domain}
  - {from: app,              to: ports_inbound}    # die Slice importiert ihren inbound-Port
  - {from: app,              to: ports_outbound}   # die Slice importiert ihre outbound-Ports
  - {from: ports_outbound,   to: domain}
  - {from: driving_adapters, to: ports_inbound}    # der treibende Adapter spricht die inbound-Ports
  - {from: driven_adapters,  to: domain}           # Adapter bilden auf/von Domain-Objekten ab
  - {from: driven_adapters,  to: ports_outbound}   # C++-SPEZIFISCH: der getriebene Adapter ERBT
                                                   # vom Port und includiert ihn deshalb. Die
                                                   # Go-Fassung hat diese Kante bewusst NICHT
                                                   # (strukturelle Interface-Erfuellung).
# Bewusst abwesend:
# * Keine ports_inbound->domain-Kante: kein inbound-Port importiert die Domain —
#   der Vertrag steht in schlichten Typen und haelt beide Seiten draussen.
# * Keine driving_adapters->app-Kante: der treibende Adapter erreicht die Use-Case
#   ausschliesslich ueber ihre inbound-Ports. Die Kante gehoert in denselben Commit
#   wie ein treibender Adapter, der eine Slice direkt importiert.
#
# port-direction-mismatch ist hier lebendig: ein driving Adapter an einem inbound-
# Port ist das Paar (driving <-> inbound), ein driven Adapter an einem inbound-Port
# ist ein Befund — die Richtung wird per Injektion verifiziert, nicht deklariert.

# Der Composition Root verdrahtet Adapter und Slices — von den Schichtregeln befreit.
composition_root: ["src/main.cpp"]

# Tests gehoeren nicht zum Produktions-Abhaengigkeitsgraphen.
exclude:
  - "tests/**"
`

const cppCMakeLists = `cmake_minimum_required(VERSION 3.20)
project(app CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)
add_compile_options(-Wall -Wextra -Wpedantic)

add_executable(app src/main.cpp)
# Modul-Root im Include-Pfad: Schicht-Header binden einander MODUL-ROOT-RELATIV ein
# ("src/hexagon/..."), weil das Architektur-Gate nur diese Form aufloest — relative und
# praefixlose Includes sind ihm unsichtbar, das Gate waere still gruen. Fuer ein flaches
# Layout ist die Zeile wirkungslos.
target_include_directories(app PRIVATE ${CMAKE_SOURCE_DIR})

enable_testing()
add_subdirectory(tests)
`

const cppTestCMakeLists = `add_executable(app_test test_main.cpp)
add_test(NAME app_test COMMAND app_test)
`

// cppClangTidy — konservativer Start-Satz (bugprone + clang-analyzer + eine Komplexitaets-
// Schranke), an cmake-xray/b-cad geeicht. Der lint-Gate ist rot/gruen (Modul 13): die
// lint-Stage laeuft clang-tidy mit --warnings-as-errors='*', jeder aktivierte Check wird
// sofort ein harter Fehler. Am trivialen Skelett feuert keiner (out-of-the-box gruen).
const cppClangTidy = `# .clang-tidy — generiert von ai-harness-init. Der lint-Gate ist rot/gruen (Modul 13):
# die lint-Stage laeuft clang-tidy mit --warnings-as-errors='*', jeder aktivierte Check
# ist ein harter Fehler. Konservativer Start-Satz; erweiterbar, wenn das Projekt waechst.
Checks: >
  -*,
  bugprone-*,
  clang-analyzer-*,
  readability-function-cognitive-complexity
WarningsAsErrors: ''
# Unverankert: clang-tidy sieht den Header-Pfad absolut (/src/src/...), ein '^src/'
# traefe ihn nie.
HeaderFilterRegex: '(^|/)src/'
FormatStyle: none
CheckOptions:
  - key: readability-function-cognitive-complexity.Threshold
    value: '25'
`

const cppDockerfileTmpl = `# syntax=docker/dockerfile:1.7
# Dockerfile — generiert von ai-harness-init (C++-Skelett). Jede Gate ist eine Stage
# (docker build --target <stage>); das Basis-Image ist TAG-gepinnt (kein
# floating). Digest bewusst weggelassen, damit CXX_VERSION (ubuntu-Tag) ein echter Knopf
# bleibt. Die Toolchain (build-essential/cmake/clang-tidy) kommt per apt im Bild-Build —
# das ist kein Host-Toolchain-Aufruf (der Guard blockt sie nur auf dem Host).
ARG CXX_VERSION={{CXX_VERSION}}

FROM ubuntu:${CXX_VERSION} AS toolchain
ENV DEBIAN_FRONTEND=noninteractive
WORKDIR /src
RUN apt-get update \
    && apt-get install --yes --no-install-recommends build-essential cmake clang-tidy \
    && rm -rf /var/lib/apt/lists/*

FROM toolchain AS build
COPY . .
RUN cmake -B build -DCMAKE_EXPORT_COMPILE_COMMANDS=ON && cmake --build build --parallel

FROM build AS test
RUN ctest --test-dir build --output-on-failure

FROM build AS lint
RUN clang-tidy --warnings-as-errors='*' -p build src/main.cpp
`

// cppMkFragmentTmpl — das C++-Code-Gate-Fragment (harness/mk/cpp.mk): lint/build/test als
// Dockerfile-Stages, an GATE_CHECKS gehaengt. Recipe-Zeilen sind TAB-eingerueckt.
const cppMkFragmentTmpl = `# harness/mk/cpp.mk — C++-Code-Gate-Fragment, generiert von ai-harness-init. Die
# C++-Gates fahren am Host mit der PATH-Toolchain (cmake/ctest, clang-tidy); die Fassung
# der Toolchain traegt die Umgebung (Inventar-Zeilen, Anwesenheits-Form). Der Pin
# CXX_VERSION legt die opt-in Image-Form fest: test-image/lint-image/build-image, das
# Image tag-gepinnt im Dockerfile. ctest und clang-tidy lesen die CMake-Ausgaben
# (compile_commands.json) — die beiden Ziele bauen die Uebersetzungseinheit darum als
# Prereq-Zug ueber build vor.
CXX_VERSION ?= {{CXX_VERSION}}
IMAGE ?= app

.PHONY: test lint build test-image lint-image build-image

test: build ## C++-Tests (ctest am Host) — IN gates (docker-los)
	ctest --test-dir build --output-on-failure

lint: build ## C++-Lint (clang-tidy am Host) — IN gates (docker-los)
	clang-tidy --warnings-as-errors='*' -p build src/main.cpp

build: ## C++-Binary bauen (cmake am Host) — IN gates (docker-los)
	cmake -B build -DCMAKE_EXPORT_COMPILE_COMMANDS=ON && cmake --build build --parallel

test-image: ## C++-Tests (ctest, Dockerfile test-Stage) — opt-in Image
	docker build --build-arg CXX_VERSION=$(CXX_VERSION) --target test -t $(IMAGE):test .

lint-image: ## C++-Lint (clang-tidy, Dockerfile lint-Stage) — opt-in Image
	docker build --build-arg CXX_VERSION=$(CXX_VERSION) --target lint -t $(IMAGE):lint .

build-image: ## C++-Binary bauen (Dockerfile build-Stage) — opt-in Image
	docker build --build-arg CXX_VERSION=$(CXX_VERSION) --target build -t $(IMAGE):build .

GATE_CHECKS += lint build test
`

// cppMixedMkFragmentTmpl — die C++-Fassung fuer den GEMISCHTEN Root (harness/mk/cpp.mk,
// wenn ein zweites Sprach-Fragment am Root liegt): modul-scoped Targets ({{MODULE}}),
// Build-Kontext {{CONTEXT}}, und die unscoped Ziele test/lint/build NUR als Praezedenz-
// Erweiterung ohne eigenes Rezept — make haengt die Praezedenz-Listen mehrerer Regeln
// zusammen, und make test/lint/build bedient beide Sprach-Kontexte ohne
// Rezept-Ueberschreibung. Welches der beiden Fragmente das eigene Rezept traegt, haengt
// vom Verlauf der add-lang-Aufrufe ab, nicht davon, wer zuerst geschrieben hat.
// GATE_CHECKS haengt die UNSCOPED Namen an (record-gates dedupliziert Praezedenz-Listen);
// die scoped Namen stehen NICHT daneben — sonst liefe der C++-Kontext in gates doppelt.
const cppMixedMkFragmentTmpl = `# harness/mk/{{MODULE}}.mk — C++-Code-Gate-Fragment (Modul {{MODULE}}), generiert von
# ai-harness-init. C++-Gates AM HOST mit der PATH-Toolchain; modul-scoped
# Targets, Kontext {{CONTEXT}} — ein zweites Sprach-Fragment liegt am Root, darum
# traegt dieses Fragment die unscoped Ziele test/lint/build nur als Praezedenz-Erweiterung
# ohne eigenes Rezept: make haengt Praezedenz-Listen mehrerer Regeln zusammen. Welches
# Fragment das eigene Rezept traegt, haengt vom Verlauf der add-lang-Aufrufe ab. Der Pin
# CXX_VERSION legt die opt-in Image-Form fest (die -image-Varianten, PIN unveraendert).
CXX_VERSION ?= {{CXX_VERSION}}

.PHONY: test lint build test-{{MODULE}} lint-{{MODULE}} build-{{MODULE}} test-{{MODULE}}-image lint-{{MODULE}}-image build-{{MODULE}}-image

test-{{MODULE}}: build-{{MODULE}} ## C++-Tests Modul {{MODULE}} (ctest am Host) — IN gates (docker-los)
	cd {{CONTEXT}} && ctest --test-dir build --output-on-failure

lint-{{MODULE}}: build-{{MODULE}} ## C++-Lint Modul {{MODULE}} (clang-tidy am Host) — IN gates (docker-los)
	cd {{CONTEXT}} && clang-tidy --warnings-as-errors='*' -p build src/main.cpp

build-{{MODULE}}: ## C++-Binary Modul {{MODULE}} bauen (cmake am Host) — IN gates (docker-los)
	cd {{CONTEXT}} && cmake -B build -DCMAKE_EXPORT_COMPILE_COMMANDS=ON && cmake --build build --parallel

test-{{MODULE}}-image: ## C++-Tests Modul {{MODULE}} (test-Stage) — opt-in Image
	docker build --build-arg CXX_VERSION=$(CXX_VERSION) --target test -t {{MODULE}}:test {{CONTEXT}}

lint-{{MODULE}}-image: ## C++-Lint Modul {{MODULE}} (lint-Stage) — opt-in Image
	docker build --build-arg CXX_VERSION=$(CXX_VERSION) --target lint -t {{MODULE}}:lint {{CONTEXT}}

build-{{MODULE}}-image: ## C++-Binary Modul {{MODULE}} bauen (build-Stage) — opt-in Image
	docker build --build-arg CXX_VERSION=$(CXX_VERSION) --target build -t {{MODULE}}:build {{CONTEXT}}

test: test-{{MODULE}}
lint: lint-{{MODULE}}
build: build-{{MODULE}}

GATE_CHECKS += test lint build
`

// cppScopedMkFragmentTmpl — die MODUL-SCOPED Fassung fuer ein Mono-Repo-Submodul unter
// {{CONTEXT}}: modul-scoped Targets (kollisionsfrei), Build-Kontext {{CONTEXT}}, Image-Tag
// inline der Modul-Name. Recipe-Zeilen sind TAB-eingerueckt.
const cppScopedMkFragmentTmpl = `# harness/mk/{{MODULE}}.mk — C++-Code-Gate-Fragment (Modul {{MODULE}}), generiert von
# ai-harness-init. C++-Gates AM HOST mit der PATH-Toolchain; modul-scoped Targets
# (kollisionsfrei im Mono-Repo), Kontext {{CONTEXT}}. Haengt an GATE_CHECKS, der
# Root-Aggregator faehrt sie via make gates. Der Pin CXX_VERSION legt die opt-in
# Image-Form fest: die -image-Varianten, PIN unveraendert. ctest und clang-tidy lesen
# die CMake-Ausgaben (compile_commands.json) — die beiden Ziele bauen die
# Uebersetzungseinheit darum als Prereq-Zug ueber build-{{MODULE}} vor.
CXX_VERSION ?= {{CXX_VERSION}}

.PHONY: test-{{MODULE}} lint-{{MODULE}} build-{{MODULE}} test-{{MODULE}}-image lint-{{MODULE}}-image build-{{MODULE}}-image

test-{{MODULE}}: build-{{MODULE}} ## C++-Tests Modul {{MODULE}} (ctest am Host) — IN gates (docker-los)
	cd {{CONTEXT}} && ctest --test-dir build --output-on-failure

lint-{{MODULE}}: build-{{MODULE}} ## C++-Lint Modul {{MODULE}} (clang-tidy am Host) — IN gates (docker-los)
	cd {{CONTEXT}} && clang-tidy --warnings-as-errors='*' -p build src/main.cpp

build-{{MODULE}}: ## C++-Binary Modul {{MODULE}} bauen (cmake am Host) — IN gates (docker-los)
	cd {{CONTEXT}} && cmake -B build -DCMAKE_EXPORT_COMPILE_COMMANDS=ON && cmake --build build --parallel

test-{{MODULE}}-image: ## C++-Tests Modul {{MODULE}} (test-Stage) — opt-in Image
	docker build --build-arg CXX_VERSION=$(CXX_VERSION) --target test -t {{MODULE}}:test {{CONTEXT}}

lint-{{MODULE}}-image: ## C++-Lint Modul {{MODULE}} (lint-Stage) — opt-in Image
	docker build --build-arg CXX_VERSION=$(CXX_VERSION) --target lint -t {{MODULE}}:lint {{CONTEXT}}

build-{{MODULE}}-image: ## C++-Binary Modul {{MODULE}} bauen (build-Stage) — opt-in Image
	docker build --build-arg CXX_VERSION=$(CXX_VERSION) --target build -t {{MODULE}}:build {{CONTEXT}}

GATE_CHECKS += lint-{{MODULE}} build-{{MODULE}} test-{{MODULE}}
`
