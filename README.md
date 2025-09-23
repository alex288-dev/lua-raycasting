# Lua Raycasting Project

This project is a classic First-Person Shooter (FPS) inspired by the legendary DOOM, built using Lua and the Love2D framework. It features a raycasting engine for rendering 3D-like environments, complete with map rendering, dynamic game assets, and interactive elements such as enemies and items.

## Project Structure
- `main.lua`: The main entry point of the application.
- `conf.lua`: Configuration file for the Love2D framework (assuming Love2D based on common Lua game development practices).
- `map.lua`: Defines the game map and its elements.
- `images/`: Contains various image assets, likely for walls, sprites, weapons, and enemies.
- `dkjson.lua`: A Lua JSON library, probably used for data parsing.
- `db.json`: A JSON database file storing game data or configurations.

## Setup

To run this project, you will need the Love2D framework.

1.  **Download Love2D:**
    Visit [love2d.org](https://love2d.org/) and download the appropriate version for your operating system.

2.  **Install Love2D:**
    Follow the installation instructions provided on the Love2D website.

## How to Run

1.  **Navigate to the project directory:**
    Open your terminal or command prompt and `cd` into the `lua-raycasting` directory.

2.  **Run the game:**
    Execute the following command:
    ```bash
    love .
    ```

    Alternatively, you can drag the project folder onto the Love2D executable.

## Features

*   Classic FPS gameplay inspired by DOOM.
*   Raycasting rendering for immersive 3D-like environments.
*   Detailed sprite handling for enemies, weapons, and interactive items.
*   Core game mechanics including weapon systems, health management, and enemy encounters.
*   Customizable maps and game elements for diverse gameplay experiences.
