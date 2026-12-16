(function () {
  const slugify = (text) => text.toLowerCase().normalize("NFKD").replace(/[^\w\s-]/g, "").trim().replace(/[\s_]+/g, "-");

  // Give each section (h2) and topic (h3) a stable anchor made from its text, e.g.
  // "1. AI agent adoption, student use and learning analytics" becomes
  // #1-ai-agent-adoption-student-use-and-learning-analytics. A repeated heading gets -2, -3 and so on.
  // scripts/Update-Index.ps1 builds the home page links the same way; keep the two in step.
  function buildDocumentContents() {
    const tocList = document.getElementById("toc-list");
    if (!tocList) {
      return;
    }

    const usedIds = new Set();
    const sections = document.createElement("ol");
    let currentTopics = null;

    document.querySelectorAll(".content h2, .content h3").forEach((heading) => {
      const label = heading.textContent.trim();
      const baseId = slugify(label);
      let id = baseId;
      for (let suffix = 2; usedIds.has(id); suffix++) {
        id = baseId + "-" + suffix;
      }
      usedIds.add(id);
      heading.id = id;

      const item = document.createElement("li");
      item.innerHTML = '<a href="#' + id + '"></a>';
      item.firstChild.textContent = label;

      if (heading.tagName === "H2") {
        currentTopics = document.createElement("ol");
        item.appendChild(currentTopics);
        sections.appendChild(item);
      } else if (currentTopics) {
        currentTopics.appendChild(item);
      }
    });

    // A section with no topics needs no empty nested list.
    sections.querySelectorAll("ol:empty").forEach((emptyList) => emptyList.remove());
    tocList.appendChild(sections);

    // On narrow screens the contents sit above the article, so start them collapsed.
    if (window.matchMedia("(max-width: 900px)").matches) {
      tocList.closest("details").open = false;
    }

    // The anchors did not exist when the browser first looked for the URL's #anchor.
    if (location.hash) {
      const target = document.getElementById(decodeURIComponent(location.hash.slice(1)));
      if (target) {
        target.scrollIntoView();
      }
    }
  }

  function buildHomeSections() {
    const chips = document.getElementById("theme-chips");
    if (!chips) {
      return;
    }

    const sectionHeadings = document.querySelectorAll(".home-content h2");
    let topicCount = 0;

    sectionHeadings.forEach((heading) => {
      let list = heading.nextElementSibling;
      while (list && list.tagName !== "UL" && list.tagName !== "H2") {
        list = list.nextElementSibling;
      }
      const count = list && list.tagName === "UL" ? list.children.length : 0;
      topicCount += count;

      if (count > 1) {
        const badge = document.createElement("span");
        badge.className = "count";
        badge.textContent = count;
        heading.appendChild(badge);
      }

      const chip = document.createElement("a");
      chip.href = "#" + heading.id;
      chip.textContent = heading.firstChild.textContent.trim();
      chips.appendChild(chip);
    });

    chips.hidden = sectionHeadings.length === 0;

    const stats = document.getElementById("hero-stats");
    if (stats && topicCount > 0) {
      stats.textContent = topicCount + " topics across " + sectionHeadings.length + " sections";
      stats.hidden = false;
    }
  }

  buildDocumentContents();
  buildHomeSections();
})();
