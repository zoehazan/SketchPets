import "dotenv/config";
import express from "express";
import cors from "cors";
import Anthropic from "@anthropic-ai/sdk";
import OpenAI from "openai";

const app = express();
app.use(cors());
app.use(express.json({ limit: "20mb" }));

const anthropic = new Anthropic({ apiKey: process.env.ANTHROPIC_API_KEY });
const openai = new OpenAI({ apiKey: process.env.OPENAI_API_KEY });

app.post("/api/generate-pet", async (req, res) => {
  const { image } = req.body;
  if (!image) return res.status(400).json({ error: "image is required" });

  // 1. Ask Claude Vision to interpret the sketch
  const visionResponse = await anthropic.messages.create({
    model: "claude-sonnet-4-6",
    max_tokens: 512,
    messages: [
      {
        role: "user",
        content: [
          {
            type: "image",
            source: { type: "base64", media_type: "image/jpeg", data: image },
          },
          {
            type: "text",
            text: `You are interpreting a child's hand-drawn sketch to bring a virtual pet to life.
Look at this sketch and respond with ONLY valid JSON — no markdown, no explanation — in exactly this shape:
{
  "name": "a short, creative, kid-friendly pet name inspired by the drawing",
  "personality": "2-3 warm, fun sentences describing the pet's personality based on how it looks",
  "imagePrompt": "a detailed prompt to generate a cute cartoon sprite of this pet on a transparent background, in a bright children's game art style"
}`,
          },
        ],
      },
    ],
  });

  let petData;
  try {
    petData = JSON.parse(visionResponse.content[0].text);
  } catch {
    return res.status(500).json({ error: "Failed to parse Claude response" });
  }

  // 2. Generate the sprite with GPT Image 1 (always returns base64)
  const imageResponse = await openai.images.generate({
    model: "gpt-image-1",
    prompt: `${petData.imagePrompt} The character must be on a fully transparent background with no floor, shadow, or background elements whatsoever.`,
    n: 1,
    size: "1024x1024",
  });

  const base64 = imageResponse.data[0].b64_json;
  res.json({
    name: petData.name,
    personality: petData.personality,
    spriteUrl: `data:image/png;base64,${base64}`,
  });
});

const port = process.env.PORT ?? 3000;
app.listen(port, () => console.log(`SketchPets backend running on :${port}`));
