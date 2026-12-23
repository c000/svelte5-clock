import adapter from '@sveltejs/adapter-static';
import { sveltekit } from '@sveltejs/kit/vite';
import { defineConfig } from 'vite';

export default defineConfig({
	plugins: [
		sveltekit({
			compilerOptions: {
				// Force runes mode for the project, except for libraries. Can be removed in svelte 6.
				runes: ({ filename }) =>
					filename.split(/[/\\]/).includes('node_modules') ? undefined : true
			},

			// Static site generation: every page is prerendered into build/.
			// See https://svelte.dev/docs/kit/adapter-static
			adapter: adapter(),

			// GitHub Pages ではリポジトリ名のサブパス（/svelte5-clock）で配信されるので、
			// ビルド時に環境変数 BASE_PATH で渡す。ローカルでは空のまま
			paths: {
				base: (process.env.BASE_PATH ?? '') as '' | `/${string}`
			}
		})
	]
});
