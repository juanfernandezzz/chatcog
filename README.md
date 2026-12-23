<img src="brand/icon.svg" width="96" alt="ChatCOG icon: an open gear with one line coming out of it">

# ChatCOG

ChatCOG (Coordinated Output Gateway) is a Rust-based engine that coordinates multiple AI web chats and merges their outputs into one, so other apps can be built on top of it.

It works on the providers' own web pages, with the accounts of the person using your app. It needs no API keys, and it never reads passwords, cookies or tokens.

## What it does

- Opens several AI chats inside your window, each one in its own panel, with sessions that stay signed in.
- Pastes a text in each chat, a different one for each if you want, and checks that it arrived whole.
- Sends only after a person said yes. There is no function that sends in one step.
- Tells you when each chat has answered, reads the answers, and saves the images and files that come with them.
- Joins the answers into one text, in the order you give. That function is proved with [Verus](https://github.com/verus-lang/verus), not only tested.
- Keeps going in the same chats, for as many turns as you need.

It does not depend on any UI toolkit. You give it a window and call `tick` once per frame, so it also works inside a library loaded by a game engine.

## Status

Early: the API can change between 0.x versions, so pin a tag. Panels work on Windows, with WebView2. Android is next. The parts that do not touch a page build everywhere.

It comes with page descriptions for ChatGPT, Claude, DeepSeek, Gemini, GLM, Grok, Kimi, MiniMax, Mistral, Muse, Perplexity and Qwen. Providers change their pages without notice, so a description can stop working until it is updated.

## Use it

```toml
[dependencies]
chatcog = { git = "https://github.com/juanfernandezzz/chatcog", tag = "v0.1.0" }
```

A plain `cargo build` is enough; you do not need Verus. This asks two chats the same question and joins their answers:

```rust,no_run
use chatcog::raw_window_handle::HasWindowHandle;
use chatcog::{
    Browser, BrowserOptions, Chat, Error, Gateway, POLL_EVERY, Tasks, Text, join, sleep, specs,
};
use std::time::Duration;

/// Call it once, and then `tasks.tick()` once per frame, on the thread that owns the window.
fn ask(window: &impl HasWindowHandle, tasks: &Tasks) -> Result<(), Error> {
    let browser = Browser::new(BrowserOptions {
        data: "my-app-data/browser".into(),
        popup_title: "My app".into(),
        app_keys: Vec::new(),
        test_pages: None,
    });
    let web = Gateway::new(specs::SPECS);
    let left = web.open(&browser, window, "main", "claude", (0.0, 0.0, 600.0, 800.0))?;
    let right = web.open(
        &browser,
        window,
        "main",
        "gemini",
        (600.0, 0.0, 600.0, 800.0),
    )?;
    tasks.spawn(async move {
        if left.await.is_err() || right.await.is_err() {
            return;
        }
        let ids = ["claude".to_string(), "gemini".to_string()];
        let question = Text::from("How does a gear pump work?");
        let texts = ids.clone().map(|id| (id, question.clone()));
        web.paste(&texts, Duration::from_secs(30)).await;

        let pending = web.prepare_send(&ids, Chat::New).await;
        if !person_says_yes(pending.destinations()).await {
            return; // Dropping it sends nothing.
        }
        pending.confirmed_by_person().await;

        while !ids.iter().all(|id| web.answered(id)) {
            if sleep(POLL_EVERY).await.is_err() {
                return;
            }
            web.poll().await;
        }
        let answers = web.read(&ids).await;
        let labelled: Vec<_> = answers
            .iter()
            .map(|(id, a)| (id.as_str(), &a.text))
            .collect();
        println!("{}", join(&labelled).to_string_lossy());
    });
    Ok(())
}

/// Your own dialog: show where it would be sent and wait for the answer.
async fn person_says_yes(destinations: &[String]) -> bool {
    println!("Send to {}?", destinations.join(" and "));
    false
}
```

To load it from another language, build your app's side as a `cdylib`: [`crates/chatcog/examples/library.rs`](crates/chatcog/examples/library.rs) is a complete one, with `start`, `tick`, `yes` and `stop`. Call `shutdown` before unloading the library.

## Rules it keeps

- A person's yes sends one time, to the destinations it showed. Your app must ask a real person: the engine cannot see who said yes.
- On a provider's page it exposes no scripts, clicks or keys, and it opens only `https:` addresses.
- Signing in, captchas and choosing a model are always up to the person.

Each provider has its own terms for its web page; read them before you build on it. ChatCOG is not affiliated with any provider.

## Work on it

```text
cargo test -p chatcog-verified
cargo test -p chatcog --lib --test tasks
cargo test -p chatcog        # on Windows it opens windows with test pages, never a provider
```

CI also runs Verus on `crates/chatcog-verified`. The public API is in English; comments and private names inside the code are in Spanish.

## Made with ChatCOG

If your app uses it, you can say so with the icon and the words "made with ChatCOG" («hecho con ChatCOG» in Spanish), linked to this repository. The terms are in [`brand/README.md`](brand/README.md).

## License

[Apache-2.0](LICENSE). The name and the icon have their own terms, in `brand/`.
